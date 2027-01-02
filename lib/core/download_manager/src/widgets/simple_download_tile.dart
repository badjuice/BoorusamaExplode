// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:readmore/readmore.dart';
import 'package:share_plus/share_plus.dart';

// Project imports:
import '../../../../foundation/networking/network_provider.dart';
import '../../../../foundation/platform.dart';
import '../../../../foundation/url_launcher.dart';
import '../../../downloads/background/types.dart';
import '../../../downloads/configs/widgets.dart';
import '../../../downloads/downloader/types.dart';
import '../../../../foundation/clipboard.dart';
import '../../../../foundation/filesystem.dart';
import '../data/file_downloader_task_client.dart';
import '../data/task_post_link.dart';
import '../providers/task_update_ex.dart';
import '../types/preparing_task.dart';

final _checkResumableProvider = FutureProvider.autoDispose.family<bool, Task>((
  ref,
  task,
) {
  return ref.watch(downloadTaskClientProvider).canResume(task);
});

class SimpleDownloadTile extends ConsumerWidget {
  const SimpleDownloadTile({
    required this.task,
    required this.onResume,
    required this.onPause,
    required this.onResumeFailed,
    required this.onRestart,
    required this.onCancel,
    this.onTap,
    super.key,
  });

  final TaskUpdate task;
  final void Function() onResume;
  final void Function() onPause;
  final void Function() onResumeFailed;
  final void Function() onRestart;
  final void Function() onCancel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metadata = DownloaderMetadata.fromJsonString(task.task.metaData);

    return DownloadTileBuilder(
      url: task.task.url,
      thumbnailUrl: metadata.thumbnailUrl,
      siteUrl: metadata.siteUrl,
      customIconUrl: metadata.profileIconUrl,
      fileSize: task.fileSize,
      networkSpeed: switch (task) {
        TaskStatusUpdate _ => null,
        // Before the first speed arrives it reads "-- MB/s", keeping its place.
        final TaskProgressUpdate p => p.hasNetworkSpeed ? p.networkSpeed : 0,
      },
      timeRemaining: switch (task) {
        TaskStatusUpdate _ => null,
        final TaskProgressUpdate p =>
          p.hasTimeRemaining ? p.timeRemaining : null,
      },
      onLongPress: () {
        Kurumi.showModalBottomSheet(
          context: context,
          builder: (_) => _ModalOptions(
            task: task,
            launcher: ref.read(externalUrlLauncherProvider),
          ),
        );
      },
      onTap: onTap,
      onCancel: task.canCancel ? onCancel : null,
      builder: (_) => RawDownloadTile(
        fileName: task.task.filename,
        date: task.task.creationTime,
        strikeThrough: task.isCanceled,
        color: task.isCanceled
            ? Kurumi.themeOf(context).colorScheme.hintColor
            : null,
        trailing: switch (task) {
          final TaskStatusUpdate s => switch (s.status) {
            TaskStatus.failed =>
              ref
                  .watch(_checkResumableProvider(task.task))
                  .when(
                    data: (value) => value
                        ? IconButton(
                            onPressed: () => onResumeFailed.call(),
                            icon: const Icon(
                              Symbols.refresh,
                              fill: 1,
                            ),
                          )
                        : IconButton(
                            onPressed: () => onRestart.call(),
                            icon: const Icon(
                              Symbols.refresh,
                              fill: 1,
                            ),
                          ),
                    loading: () => const Center(
                      child: SizedBox(
                        height: 12,
                        width: 12,
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (e, _) => const SizedBox.shrink(),
                  ),
            TaskStatus.paused => IconButton(
              onPressed: () => onResume.call(),
              icon: const Icon(
                Symbols.play_arrow,
                fill: 1,
              ),
            ),
            TaskStatus.running => IconButton(
              onPressed: () => onPause(),
              icon: const Icon(
                Symbols.pause,
                fill: 1,
              ),
            ),
            TaskStatus.complete => const Icon(
              Symbols.download_done,
              color: Colors.green,
            ),
            TaskStatus.enqueued => const SizedBox.shrink(),
            TaskStatus.notFound || TaskStatus.canceled => IconButton(
              onPressed: () => onRestart.call(),
              icon: const Icon(
                Symbols.refresh,
                fill: 1,
              ),
            ),
            TaskStatus.waitingToRetry => const Center(
              child: CircularProgressIndicator(),
            ),
          },
          TaskProgressUpdate _ => IconButton(
            onPressed: () => onPause(),
            icon: const Icon(
              Symbols.pause,
              fill: 1,
            ),
          ),
        },
        subtitle: switch (task) {
          final TaskStatusUpdate s => _TaskSubtitle(task: s),
          final TaskProgressUpdate p =>
            p.progress >= 0
                ? KurumiLinearProgressIndicator(
                    value: p.progress,
                    trailing: Text(
                      '${(p.progress * 100).floor()}%',
                    ),
                  )
                : const SizedBox.shrink(),
        },
        url: task.task.url,
      ),
    );
  }
}

final _filePathProvider = FutureProvider.autoDispose.family<String, Task>(
  (ref, task) => ref.watch(downloadTaskClientProvider).filePath(task),
);

class _TaskSubtitle extends ConsumerWidget {
  const _TaskSubtitle({
    required this.task,
  });

  final TaskStatusUpdate task;

  String _prettifyFilePathIfNeeded(String path, AppPlatform platform) {
    if (platform.isAndroid) {
      if (path.startsWith('/storage/emulated/0/')) {
        return path.replaceAll('/storage/emulated/0/', '/');
      }
    }

    return path;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = task.status;
    final exception = task.exception;
    final theme = Kurumi.themeOf(context);
    final waitingForWifi =
        task.task.requiresWiFi &&
        !ref.watch(connectedToWifiProvider) &&
        status == TaskStatus.enqueued;
    final platform = ref.watch(appPlatformProvider);

    return ReadMoreText(
      exception == null
          ? isPreparingTask(task.task)
                ? context.t.download.status.preparing
                : waitingForWifi
                ? context.t.download.status.waiting_for_wifi
                : switch (status) {
                    TaskStatus.complete =>
                      ref
                          .watch(_filePathProvider(task.task))
                          .maybeWhen(
                            data: (data) =>
                                _prettifyFilePathIfNeeded(data, platform),
                            orElse: () => '...',
                          ),
                    _ => status.name.sentenceCase,
                  }
          : '${exception.getErrorDescription()} ',
      trimLines: 1,
      trimMode: TrimMode.Line,
      trimCollapsedText: context.t.misc.trailing_more,
      trimExpandedText: context.t.misc.trailing_less,
      lessStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.primary,
      ),
      moreStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.primary,
      ),
      style: TextStyle(
        color: theme.colorScheme.hintColor,
        fontSize: 12,
      ),
    );
  }
}

class _ModalOptions extends ConsumerWidget {
  const _ModalOptions({
    required this.task,
    required this.launcher,
  });

  final TaskUpdate task;
  final ExternalUrlLauncher launcher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigator = Navigator.of(context);
    // The destination path exists before the download does; only a file on
    // disk can be shared or opened.
    final path = switch (ref.watch(_existingFileProvider(task.task))) {
      AsyncData(:final value?) => value,
      _ => null,
    };
    final postLink = taskPostLink(ref, task.task);
    final t = context.t.download.item_options;

    Widget option(IconData icon, String title, VoidCallback onTap) => ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        navigator.pop();
        onTap();
      },
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              const KurumiDragLine(),
              const SizedBox(height: 8),
              if (postLink != null) ...[
                option(
                  Symbols.article,
                  t.open_post_page,
                  () => launchExternalUrlString(postLink, launcher: launcher),
                ),
                option(
                  Symbols.link,
                  t.copy_post_link,
                  () => AppClipboard.copyWithDefaultToast(context, postLink),
                ),
              ],
              option(
                Symbols.open_in_browser,
                t.open_file_link,
                () =>
                    launchExternalUrlString(task.task.url, launcher: launcher),
              ),
              option(
                Symbols.content_copy,
                t.copy_file_link,
                () => AppClipboard.copyWithDefaultToast(context, task.task.url),
              ),
              if (path != null)
                option(
                  Symbols.share,
                  context.t.post.detail.share.file,
                  () => SharePlus.instance.share(
                    ShareParams(
                      files: [XFile(path)],
                      subject: task.task.filename,
                    ),
                  ),
                ),
              if (task case TaskStatusUpdate(:final exception?))
                option(
                  Symbols.error,
                  t.copy_error,
                  () => AppClipboard.copyWithDefaultToast(
                    context,
                    [
                      task.task.url,
                      ?exception.getErrorDescription(),
                      exception.description,
                    ].join('\n'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

final _existingFileProvider = FutureProvider.autoDispose.family<String?, Task>((
  ref,
  task,
) async {
  final path = await ref.watch(_filePathProvider(task).future);
  return await ref.read(appFileSystemProvider).fileExists(path) ? path : null;
});

extension TaskCancelX on TaskUpdate {
  bool get isCanceled => switch (this) {
    final TaskStatusUpdate u => u.status == TaskStatus.canceled,
    TaskProgressUpdate _ => false,
  };

  bool get canCancel => switch (this) {
    final TaskStatusUpdate u => switch (u.status) {
      TaskStatus.failed => false,
      TaskStatus.paused => false,
      TaskStatus.running => true,
      TaskStatus.enqueued => true,
      TaskStatus.complete => false,
      TaskStatus.notFound => false,
      TaskStatus.canceled => false,
      TaskStatus.waitingToRetry => true,
    },
    TaskProgressUpdate _ => true,
  };
}

extension TaskExceptionX on TaskException {
  String? getErrorDescription() => readableTaskError(this);
}
