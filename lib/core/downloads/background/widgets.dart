// Dart imports:
import 'dart:async';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:kurumi/cupertino.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../foundation/loggers.dart';
import '../../../foundation/media_scanner.dart';
import '../../../foundation/path.dart' as path;
import '../../../foundation/platform.dart';
import '../../configs/config/providers.dart';
import '../../ddos/handler/providers.dart';
import '../../ddos/solver/types.dart';
import '../../download_manager/providers.dart';
import '../../settings/providers.dart';
import '../downloader/types.dart' show DownloaderMetadata;
import '../history/providers.dart';
import '../history/types.dart';
import '../sidecar/data.dart';
import '../sidecar/providers.dart';
import 'providers.dart';
import 'types.dart';

class BackgroundDownloadRuntime extends ConsumerStatefulWidget {
  const BackgroundDownloadRuntime({
    required this.child,
    super.key,
  });

  final Widget child;
  @override
  ConsumerState<BackgroundDownloadRuntime> createState() =>
      _BackgroundDownloadRuntimeState();
}

class _BackgroundDownloadRuntimeState
    extends ConsumerState<BackgroundDownloadRuntime> {
  final _attempts = <String, ProtectionAttempt>{};
  final _extensionRetries = <String, int>{};

  late StreamSubscription<TaskUpdate> downloadUpdates;

  Future<void> _update(TaskUpdate update) async {
    if (update case final TaskStatusUpdate status) {
      _logStatus(status);
      try {
        // A retry replaces this update with the ones of the retried task.
        if (await _handleStatus(status)) return;
      } catch (error) {
        ref
            .read(loggerProvider)
            .error(
              'Download',
              'Status handling failed: ${error.runtimeType}',
              sensitiveMessage: error.toString(),
            );
      }
    }

    ref.read(downloadTaskEventIngressProvider).publish(update);

    if (update case TaskStatusUpdate(:final task, :final status)) {
      unawaited(_recordHistory(task, status));
    }
  }

  void _logStatus(TaskStatusUpdate update) {
    final logger = ref.read(loggerProvider);
    final name = update.task.filename;
    final host = Uri.tryParse(update.task.url)?.host ?? '?';

    switch (update) {
      case TaskStatusUpdate(status: TaskStatus.failed, :final exception):
        final http = switch (exception) {
          final TaskHttpException e when e.httpResponseCode > 0 =>
            ' HTTP ${e.httpResponseCode}',
          _ => '',
        };
        logger.error(
          'Download',
          'Failed $name from $host: '
              '${exception?.exceptionType ?? 'unknown'}$http '
              '${exception?.description ?? ''}',
          sensitiveMessage:
              'Failed $name: ${update.task.url} '
              '${exception?.description ?? ''}$http',
        );
      case TaskStatusUpdate(status: TaskStatus.notFound):
        logger.warn('Download', 'Not found (HTTP 404) $name from $host');
      case TaskStatusUpdate(status: TaskStatus.complete):
        logger.info('Download', 'Completed $name from $host');
      case TaskStatusUpdate(status: TaskStatus.canceled):
        logger.info('Download', 'Canceled $name');
      case TaskStatusUpdate(status: TaskStatus.waitingToRetry):
        logger.warn('Download', 'Waiting to retry $name from $host');
      case TaskStatusUpdate():
        break;
    }
  }

  Future<bool> _handleStatus(TaskStatusUpdate update) async {
    {
      // Includes undelivered native completion updates replayed after restart.
      // The headless callback handles completion while the app is not running.
      try {
        if (DownloaderMetadata.fromJsonString(update.task.metaData).sidecarId !=
            null) {
          final store = await ref.read(sidecarStoreProvider.future);
          await finishDownloadSidecar(update, store: store);
        }
      } catch (error) {
        ref
            .read(loggerProvider)
            .error(
              'Download',
              'Metadata finalization failed: ${error.runtimeType}',
              sensitiveMessage: error.toString(),
            );
      }
      final attempt = _attempts.putIfAbsent(
        update.task.taskId,
        () => ref
            .read(httpDdosProtectionBypassProvider)
            .beginAttempt(
              Uri.parse(update.task.url),
              ProtectionSource.download,
            ),
      );
      attempt.record(
        DownloadStatusObserved(
          taskId: update.task.taskId,
          status: update.status.name,
          httpStatus: TaskErrorAdapter(update).response.statusCode,
          errorType: update.exception?.runtimeType.toString(),
          retries: attempt.retries,
        ),
        sensitive: ProtectionRequestDetails(Uri.parse(update.task.url)),
      );
      attempt.observeHeaders(update.task.headers);
      if (update.status case TaskStatus.complete) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) async {
            final path = await update.task.filePath();
            final platform = ref.read(appPlatformProvider);
            if (platform.isAndroid) {
              await MediaScanner.loadMedia(path: path);
            } else if (platform.isIOS) {
              try {
                final hasAccess = await Gal.hasAccess(toAlbum: true);
                if (!hasAccess) {
                  await Gal.requestAccess(toAlbum: true);
                }
                await Gal.putImage(path);
              } on GalException catch (e) {
                debugPrint('Failed to save image to gallery: ${e.type}');
              }
            }
          },
        );
      } else if (update.status case TaskStatus.notFound) {
        // retry 404 url
        var willRetry = false;
        try {
          final config = ref.readConfigAuth;

          final tried = _extensionRetries.update(
            update.task.taskId,
            (n) => n + 1,
            ifAbsent: () => 1,
          );

          if (config.booruType.hasUnknownFullImageUrl && tried <= 3) {
            willRetry = true;
            await Future<void>.delayed(const Duration(seconds: 1));
            final ext = path.extension(update.task.url);
            final newExt = switch (ext.toLowerCase()) {
              '.jpg' => '.png',
              '.png' => '.webp',
              _ => '.jpg',
            };

            final newUrl = removeFileExtension(update.task.url) + newExt;
            final newFileName =
                removeFileExtension(update.task.filename) + newExt;

            final newTask = update.task.copyWith(
              url: newUrl,
              filename: newFileName,
            );

            await FileDownloader().enqueue(newTask);
          }
        } catch (_) {
          willRetry = false;
        }

        if (willRetry) return true;
      } else if (update.status == TaskStatus.failed) {
        final handled = await ref
            .read(httpDdosProtectionBypassProvider)
            .handleError(TaskErrorAdapter(update), attempt: attempt);
        if (handled) {
          attempt.record(const RetryPreparationStarted());
          try {
            ref.invalidate(bypassDdosHeadersProvider);
            final headers = await ref.read(
              bypassDdosHeadersProvider(update.task.url).future,
            );
            attempt.retries++;
            attempt.record(RetryDispatched(attempt.retries));
            final enqueued = await FileDownloader().retryTask(
              update.task,
              bypassHeaders: headers,
              onPrepared: attempt.observeHeaders,
            );
            attempt.record(RetryEnqueued(enqueued));
            if (!enqueued) _attempts.remove(update.task.taskId);
            return true;
          } catch (error) {
            attempt.record(
              ProtectionOperationFailed(
                ProtectionOperation.enqueueRetry,
                error.runtimeType.toString(),
              ),
            );
            _attempts.remove(update.task.taskId);
            rethrow;
          }
        }
      }
      if (update.status.isFinalState) {
        _attempts.remove(update.task.taskId);
        if (update.status != TaskStatus.notFound) {
          _extensionRetries.remove(update.task.taskId);
        }
      }
    }

    return false;
  }

  Future<void> _recordHistory(Task task, TaskStatus status) async {
    final metadata = DownloaderMetadata.fromJsonString(task.metaData);
    final (siteUrl, postId) = (metadata.siteUrl, metadata.postId);
    if (siteUrl == null || postId == null) return;

    final history = ref.read(downloadHistoryProvider.notifier);

    switch (status) {
      case TaskStatus.complete:
        await history.markDownloaded(
          DownloadedPost(
            siteUrl: siteUrl,
            postId: postId,
            downloadedAt: DateTime.now(),
            filePath: await task.filePath(),
            thumbnailUrl: metadata.thumbnailUrl,
            isVideo: metadata.isVideo,
          ),
        );
      case TaskStatus.failed || TaskStatus.canceled || TaskStatus.notFound:
        await history.clearPending((siteUrl: siteUrl, postId: postId));
      case TaskStatus.enqueued ||
          TaskStatus.running ||
          TaskStatus.waitingToRetry ||
          TaskStatus.paused:
        break;
    }
  }

  @override
  void initState() {
    super.initState();
    final tq = MemoryTaskQueue()
      ..minInterval = const Duration(milliseconds: 50);

    FileDownloader().addTaskQueue(tq);

    ref
        .read(loggerProvider)
        .info('Download', 'backend configured androidCronet=true');
    configureDownloader(
      maxConcurrent: ref.read(
        settingsProvider.select((s) => s.maxConcurrentDownloads),
      ),
    );

    downloadUpdates = FileDownloader().updates.listen((update) {
      unawaited(_update(update));
    });

    unawaited(_restoreHistory());
  }

  Future<void> _restoreHistory() async {
    try {
      await FileDownloader().trackTasks();
      final records = await FileDownloader().database.allRecords();
      final active = await FileDownloader().allTasks(allGroups: true);
      if (!mounted) return;

      // Records left running or enqueued by a killed session are stale unless
      // the downloader still holds the task. Those are shown as failed so they
      // can be retried, and their frozen notifications are removed.
      final interrupted = [
        for (final r in records)
          if (!r.status.isFinalState &&
              r.status != TaskStatus.paused &&
              !active.contains(r.task))
            TaskRecord(
              r.task,
              TaskStatus.failed,
              r.progress,
              r.expectedFileSize,
              TaskException(kInterruptedDownloadMessage),
            ),
      ];
      final notifications = ref.read(downloadNotificationsProvider);
      for (final r in interrupted) {
        await FileDownloader().database.updateRecord(r);
        unawaited(notifications.cancelNativeTaskNotification(r.taskId));
      }
      if (!mounted) return;

      ref.read(downloadTaskUpdatesProvider.notifier).restore([
        for (final r in records)
          if (r.status.isFinalState || r.status == TaskStatus.paused)
            TaskStatusUpdate(r.task, r.status, r.exception)
          else if (active.contains(r.task) &&
              r.status == TaskStatus.running &&
              r.progress >= 0)
            TaskProgressUpdate(r.task, r.progress, r.expectedFileSize)
          else if (active.contains(r.task))
            TaskStatusUpdate(r.task, TaskStatus.enqueued),
        for (final r in interrupted)
          TaskStatusUpdate(r.task, r.status, r.exception),
      ]);
    } catch (error) {
      ref
          .read(loggerProvider)
          .error(
            'Download',
            'History restore failed: ${error.runtimeType}',
            sensitiveMessage: error.toString(),
          );
    }
  }

  @override
  void dispose() {
    super.dispose();
    downloadUpdates.cancel();
    _attempts.clear();
    FileDownloader().resetUpdates();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      settingsProvider.select((s) => s.maxConcurrentDownloads),
      (_, next) => configureDownloader(maxConcurrent: next),
    );
    ref.listen(sidecarRecoveryProvider, (_, next) {
      if (next case AsyncError(:final error)) {
        ref
            .read(loggerProvider)
            .error(
              'Download',
              'Metadata recovery failed: ${error.runtimeType}',
              sensitiveMessage: error.toString(),
            );
      }
    });
    return widget.child;
  }
}

String removeFileExtension(String url) {
  final lastDotIndex = url.lastIndexOf('.');
  if (lastDotIndex != -1) {
    return url.substring(0, lastDotIndex);
  } else {
    // If there is no '.', return the original URL
    return url;
  }
}

const kInterruptedDownloadMessage =
    'Interrupted: the download stopped before it finished, for example '
    'because storage was full or the app was closed';

/// Space, in MB, that must stay free on the device after a download. Below
/// that the download fails with an "Insufficient space" error instead of
/// filling the storage.
const kDownloadFreeSpaceMarginMb = 100;

void configureDownloader({required int maxConcurrent}) {
  unawaited(
    FileDownloader().configure(
      globalConfig: [
        (Config.holdingQueue, (maxConcurrent, null, null)),
        (Config.checkAvailableSpace, kDownloadFreeSpaceMarginMb),
      ],
      androidConfig: (Config.useCronet, true),
    ),
  );
}
