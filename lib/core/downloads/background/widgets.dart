// Dart imports:
import 'dart:async';
import 'dart:io';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:kurumi/cupertino.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../foundation/filesystem.dart';
import '../../../foundation/loggers.dart';
import '../../../foundation/media_scanner.dart';
import '../../../foundation/path.dart' as path;
import '../../../foundation/platform.dart';
import '../../../foundation/ui_stall_watch.dart';
import '../../configs/config/providers.dart';
import '../../ddos/handler/providers.dart';
import '../../ddos/solver/types.dart';
import '../../download_manager/providers.dart';
import '../../download_manager/types.dart';
import '../../settings/providers.dart';
import '../../settings/types.dart';
import '../../stats/providers.dart';
import '../downloader/providers.dart'
    show PendingLookup, pendingLookupsProvider;
import '../downloader/types.dart' show DownloaderMetadata;
import '../history/providers.dart';
import '../history/src/folder_scan.dart';
import '../history/types.dart';
import '../sidecar/data.dart';
import '../sidecar/providers.dart';
import 'download_event_log.dart';
import 'download_reconciler.dart';
import 'lookup_keep_alive.dart';
import 'providers.dart';
import 'stall_watch.dart';
import 'types.dart';
import 'web_page_check.dart';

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

  final _eventLog = DownloadEventLog();
  final _reconciler = DownloadReconciler();
  Timer? _reconcileTimer;
  final _stalls = StallWatch();
  final _queue = QueueWatch();
  final _unstalling = <String>{};
  Timer? _stallTimer;
  final _keepAlive = LookupKeepAlive();
  ProviderSubscription<Set<PendingLookup>>? _keepAliveSub;
  var _reconcileTicks = 0;
  var _reconciling = false;
  late final Logger _logger = ref.read(loggerProvider);
  late StreamSubscription<TaskUpdate> downloadUpdates;

  Future<void> _update(TaskUpdate update) async {
    final logger = ref.read(loggerProvider);
    for (final line in _eventLog.describe(update)) {
      logger.log(
        'Download',
        line.message,
        level: line.level,
        sensitiveMessage: line.sensitiveMessage,
      );
    }
    if (await _trackStall(update)) return;
    if (update case final TaskStatusUpdate status) {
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
        final file = await update.task.filePath();
        if (await isWebPageFile(file)) {
          ref
              .read(loggerProvider)
              .warn(
                'Download',
                'Discarded ${update.task.filename}: the site sent a web page',
              );
          try {
            await File(file).delete();
          } catch (_) {}
          final failed = TaskStatusUpdate(
            update.task,
            TaskStatus.failed,
            TaskException(kWebPageInsteadOfFileMessage),
          );
          await FileDownloader().database.updateRecord(
            TaskRecord(
              update.task,
              TaskStatus.failed,
              0,
              -1,
              failed.exception,
            ),
          );
          if (mounted) await _update(failed);
          return true;
        }
      }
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

            await FileDownloader().enqueueTracked(newTask);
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
        final filePath = await task.filePath();
        await history.markDownloaded(
          DownloadedPost(
            siteUrl: siteUrl,
            postId: postId,
            downloadedAt: DateTime.now(),
            filePath: filePath,
            thumbnailUrl: metadata.thumbnailUrl,
            isVideo: metadata.isVideo,
            tags: metadata.tags,
          ),
        );
        unawaited(ref.read(dataUsageProvider.notifier).recordFile(filePath));
      case TaskStatus.failed || TaskStatus.canceled || TaskStatus.notFound:
        await history.clearPending((siteUrl: siteUrl, postId: postId));
      case TaskStatus.enqueued ||
          TaskStatus.running ||
          TaskStatus.waitingToRetry ||
          TaskStatus.paused:
        break;
    }
  }

  UiStallWatch? _uiStallWatch;
  ProviderSubscription<Object?>? _backfillSub;

  /// Link lookups come first; rebuilding tags keeps the app up otherwise.
  void _updateKeepAlive() {
    final lookups = ref.read(pendingLookupsProvider).length;
    final backfill = ref.read(tagBackfillProvider);
    unawaited(switch ((lookups, backfill.active)) {
      (> 0, _) || (_, false) => _keepAlive.update(lookups),
      _ => _keepAlive.update(
        backfill.left,
        title: 'Rebuilding tags of downloads',
        unit: 'posts left',
      ),
    });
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
    final settings = ref.read(settingsProvider);
    configureDownloader(
      maxConcurrent: settings.maxConcurrentDownloads,
      maxPerSite: settings.maxDownloadsPerSite,
      paused: settings.downloadsPaused,
    );

    downloadUpdates = FileDownloader().updates.listen(
      (update) => unawaited(_update(update)),
      onError: (Object error) => ref
          .read(loggerProvider)
          .error(
            'Download',
            'Update stream error: ${error.runtimeType}',
            sensitiveMessage: error.toString(),
          ),
    );
    _logger.info('Download', 'Listening for download updates');
    _uiStallWatch = UiStallWatch(
      onStall: (busy) => _logger.warn(
        'Performance',
        'UI thread busy for ${(busy.inMilliseconds / 1000).toStringAsFixed(1)}'
            ' s with ${ref.read(downloadTaskUpdatesProvider).tasks.values.fold(0, (n, g) => n + g.length)}'
            ' download updates listed',
      ),
    )..start();

    _keepAliveSub = ref.listenManual(
      pendingLookupsProvider,
      (_, _) => _updateKeepAlive(),
    );
    _backfillSub = ref.listenManual(
      tagBackfillProvider.select((s) => (s.active, s.left)),
      (_, _) => _updateKeepAlive(),
    );
    unawaited(_restoreHistory().then((_) => _rebuildFromFolder()));
    // After the app was killed, posts still waiting for a file link are gone
    // from the queue; look them up again once the first frame is up.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        unawaited(_resumePendingLookups());
        ref.read(tagBackfillProvider.notifier).resumeIfWanted();
      },
    );
    _reconcileTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => unawaited(_reconcile()),
    );
    // Not tied to the app being on screen: stuck downloads in the
    // background are the ones nobody is watching.
    _stallTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_restartStalled()),
    );
  }

  /// Returns true when the update belongs to a stuck download being
  /// restarted, so it isn't shown: the download goes on as before.
  Future<bool> _trackStall(TaskUpdate update) async {
    final id = update.task.taskId;
    switch (update) {
      case TaskProgressUpdate(:final progress) when progress >= 0:
        _stalls.moved(id);
      case TaskStatusUpdate(status: TaskStatus.running):
        _stalls.moved(id);
      case TaskStatusUpdate(status: TaskStatus.paused, :final task)
          when _unstalling.remove(id):
        if (task is DownloadTask) await FileDownloader().resume(task);
        return true;
      // The pause found nothing to resume from: start it over.
      case TaskStatusUpdate(status: TaskStatus.failed, :final task)
          when _unstalling.remove(id):
        await FileDownloader().enqueueTracked(task);
        return true;
      case TaskStatusUpdate(:final status) when status.isFinalState:
        _stalls.finished(id);
      case TaskStatusUpdate():
        _stalls.stopped(id);
      case TaskProgressUpdate():
        break;
    }
    return false;
  }

  /// Re-applies the queue limits when downloads wait with none running,
  /// which makes the downloader look at its queue again.
  void _nudgeStuckQueue(Settings settings) {
    final state = ref.read(downloadTaskUpdatesProvider);
    final updates = state.tasks.values.expand((u) => u);
    final waiting = updates.any(
      (u) =>
          u is TaskStatusUpdate &&
          u.status == TaskStatus.enqueued &&
          !isPreparingTask(u.task),
    );
    final running = updates.any(
      (u) =>
          u is TaskProgressUpdate ||
          (u is TaskStatusUpdate && u.status == TaskStatus.running),
    );
    if (!_queue.isStuck(anyRunning: running, anyWaiting: waiting)) return;

    _logger.warn(
      'Download',
      'Queued downloads waited ${kQueueStallLimit.inMinutes} min with none '
          'running, restarting the queue',
    );
    configureDownloader(
      maxConcurrent: settings.maxConcurrentDownloads,
      maxPerSite: settings.maxDownloadsPerSite,
    );
  }

  /// Pauses each stuck download; its paused update then resumes it, which
  /// opens a new connection and keeps the bytes already saved.
  Future<void> _restartStalled() async {
    if (!mounted) return;
    final settings = ref.read(settingsProvider);
    if (settings.downloadsPaused) return;
    _nudgeStuckQueue(settings);
    for (final id in _stalls.takeStalled()) {
      final task = await FileDownloader().taskForId(id);
      if (task is! DownloadTask) continue;
      _logger.warn(
        'Download',
        'No progress for ${kStallLimit.inMinutes} min, restarting $id',
      );
      _unstalling.add(id);
      if (!await FileDownloader().pause(task)) _unstalling.remove(id);
    }
  }

  /// Downloads the app still shows as queued or running are checked against
  /// the downloader and the disk, so a missed update can't leave them stuck.
  Future<void> _reconcile() async {
    if (_reconciling || !mounted) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _reconciling = true;
    try {
      final records = await FileDownloader().database.allRecords();
      if (!mounted) return;
      final manager = ref.read(downloadTaskUpdatesProvider.notifier);

      // A finish whose update never reached the manager left it showing the
      // download as waiting; the stored record has the real outcome.
      final byId = {for (final r in records) r.taskId: r};
      final healed = [
        for (final task in manager.unfinished())
          if (byId[task.taskId] case final r? when r.status.isFinalState) r,
      ];
      if (healed.isNotEmpty) {
        _logger.info(
          'Download',
          'Updated ${healed.length} downloads the manager showed as unfinished',
        );
      }
      for (final r in healed) {
        if (!mounted) return;
        await _update(TaskStatusUpdate(r.task, r.status, r.exception));
      }

      final waiting = records.where(
        (r) => !r.status.isFinalState && r.status != TaskStatus.paused,
      );
      if (waiting.isEmpty) return;

      final active = await FileDownloader().allTasks(allGroups: true);
      final fs = ref.read(appFileSystemProvider);
      final settled = await _reconciler.settle(
        records: waiting,
        active: active,
        fileExists: (task) async => fs.fileExistsSync(await task.filePath()),
        interruptedMessage: kInterruptedDownloadMessage,
      );
      if (!mounted) return;

      if (_reconcileTicks++ % 8 == 0 || settled.isNotEmpty) {
        _logger.info(
          'Download',
          'Check: ${waiting.length} waiting, ${active.length} held by the '
              'downloader, ${settled.length} settled. '
              '${DownloaderDiagnostics.describe()}',
        );
      }
      // A download whose updates never reached the app is stored but not
      // listed; show it so it doesn't vanish while the downloader holds it.
      bool isListed(TaskRecord r) => manager.lists(r.taskId);
      final settledIds = {for (final r in settled) r.taskId};
      final unlisted = [
        for (final r in waiting)
          if (!isListed(r) && !settledIds.contains(r.taskId)) r,
      ];
      if (unlisted.isNotEmpty) {
        _logger.info(
          'Download',
          'Listed ${unlisted.length} stored downloads missing from the manager',
        );
      }
      for (final r in unlisted) {
        if (!mounted) return;
        // It may have finished or been listed during the checks above.
        final now = await FileDownloader().database.recordForId(r.taskId);
        if (!mounted) return;
        if (now == null || now.status.isFinalState || isListed(now)) continue;
        await _update(TaskStatusUpdate(now.task, now.status));
      }

      for (final r in settled) {
        await FileDownloader().database.updateRecord(r);
        if (!mounted) return;
        await _update(TaskStatusUpdate(r.task, r.status, r.exception));
      }
    } catch (e) {
      _logger.warn('Download', 'Download check failed: $e');
    } finally {
      _reconciling = false;
    }
  }

  Future<void> _resumePendingLookups() async {
    if (!mounted) return;
    try {
      final result = await ref
          .read(postLinkQueueProvider.notifier)
          .resumeSaved();
      if (result case final r?) {
        _logger.info(
          'Download',
          'Requeued ${r.queued} posts left waiting for a file link '
              '(${r.missing} not found, ${r.noProfile} without a profile)',
        );
      }
    } catch (e) {
      _logger.warn('Download', 'Could not requeue saved posts: $e');
    }
  }

  Future<void> _rebuildFromFolder() async {
    if (!mounted || !isAndroid()) return;
    try {
      final added = await ref
          .read(downloadedFolderScanProvider.notifier)
          .scan();
      if (added > 0) {
        _logger.info(
          'Download',
          'Added $added files from the download folder to Downloaded',
        );
      }
    } catch (e) {
      _logger.warn('Download', 'Download folder scan failed: $e');
    }
  }

  Future<void> _restoreHistory() async {
    try {
      await FileDownloader().trackTasks();
      final records = await FileDownloader().database.allRecords();
      final active = {
        for (final t in await FileDownloader().allTasks(allGroups: true))
          t.taskId,
      };
      if (!mounted) return;

      // Records left running or enqueued by a killed session are stale unless
      // the downloader still holds the task. Those are shown as failed so they
      // can be retried, and their frozen notifications are removed.
      final interrupted = [
        for (final r in records)
          if (!r.status.isFinalState &&
              r.status != TaskStatus.paused &&
              !active.contains(r.taskId))
            TaskRecord(
              r.task,
              TaskStatus.failed,
              r.progress,
              r.expectedFileSize,
              TaskException(kInterruptedDownloadMessage),
            ),
      ];
      ref
          .read(loggerProvider)
          .info(
            'Download',
            'Restored ${records.length} download records '
                '(${active.length} held by the downloader, '
                '${interrupted.length} interrupted)',
          );
      ref.read(downloadTaskUpdatesProvider.notifier).restore([
        for (final r in records)
          if (r.status.isFinalState || r.status == TaskStatus.paused)
            TaskStatusUpdate(r.task, r.status, r.exception)
          else if (active.contains(r.taskId) &&
              r.status == TaskStatus.running &&
              r.progress >= 0)
            TaskProgressUpdate(r.task, r.progress, r.expectedFileSize)
          else if (active.contains(r.taskId))
            TaskStatusUpdate(r.task, TaskStatus.enqueued),
        for (final r in interrupted)
          TaskStatusUpdate(r.task, r.status, r.exception),
      ]);
      ref.read(downloadsRestoredProvider.notifier).markRestored();

      // Written after the list is shown, so a long history doesn't keep the
      // download manager on its loading screen.
      final notifications = ref.read(downloadNotificationsProvider);
      await Future.wait([
        for (final r in interrupted) ...[
          FileDownloader().database.updateRecord(r),
          notifications.cancelNativeTaskNotification(r.taskId),
        ],
      ]);
    } catch (error) {
      ref
          .read(loggerProvider)
          .error(
            'Download',
            'History restore failed: ${error.runtimeType}',
            sensitiveMessage: error.toString(),
          );
    } finally {
      if (mounted) ref.read(downloadsRestoredProvider.notifier).markRestored();
    }
  }

  @override
  void dispose() {
    // The stream is shared: resetting it here would cut off a runtime that
    // replaced this one and already subscribed.
    unawaited(downloadUpdates.cancel());
    _reconcileTimer?.cancel();
    _stallTimer?.cancel();
    _uiStallWatch?.stop();
    _keepAliveSub?.close();
    _backfillSub?.close();
    unawaited(_keepAlive.update(0));
    _attempts.clear();
    _logger.info(
      'Download',
      'Stopped listening for download updates after ${_eventLog.events} events',
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      settingsProvider.select(
        (s) => (
          s.maxConcurrentDownloads,
          s.maxDownloadsPerSite,
          s.downloadsPaused,
        ),
      ),
      (_, next) => configureDownloader(
        maxConcurrent: next.$1,
        maxPerSite: next.$2,
        paused: next.$3,
      ),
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

void configureDownloader({
  required int maxConcurrent,
  int maxPerSite = 0,
  bool paused = false,
}) {
  unawaited(
    FileDownloader().configure(
      globalConfig: [
        (
          Config.holdingQueue,
          // A limit of 0 holds every queued download until it is raised.
          (
            paused ? 0 : maxConcurrent,
            maxPerSite > 0 ? maxPerSite : null,
            null,
          ),
        ),
        (Config.checkAvailableSpace, kDownloadFreeSpaceMarginMb),
        // Every download runs as a foreground service. Background jobs are
        // cut after 10 minutes, and phones like Xiaomi's stop them sooner.
        (Config.runInForeground, Config.always),
      ],
      androidConfig: (Config.useCronet, true),
    ),
  );
}
