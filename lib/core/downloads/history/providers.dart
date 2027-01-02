// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../foundation/filesystem.dart';
import '../../download_manager/providers.dart';
import '../../download_manager/types.dart';
import '../background/types.dart';
import '../downloader/types.dart' show DownloaderMetadata;
import 'src/repo_io.dart' if (dart.library.js_interop) 'src/repo_web.dart';
import 'types.dart';

export 'src/repo_io.dart' if (dart.library.js_interop) 'src/repo_web.dart';

final downloadHistoryProvider =
    AsyncNotifierProvider<DownloadHistoryNotifier, DownloadHistoryState>(
      DownloadHistoryNotifier.new,
    );

final postDownloadStatusProvider =
    Provider.family<PostDownloadStatus, DownloadedPostKey>(
      (ref, key) => ref.watch(
        downloadHistoryProvider.select(
          (state) => state.value?.statusOf(key) ?? PostDownloadStatus.none,
        ),
      ),
    );

/// The downloaded file of a post, when it is still on the device.
final downloadedFilePathProvider = FutureProvider.autoDispose
    .family<String?, DownloadedPostKey>((ref, key) async {
      if (ref.watch(postDownloadStatusProvider(key)) !=
          PostDownloadStatus.downloaded) {
        return null;
      }
      final repo = await ref.watch(downloadedPostRepoProvider.future);
      final path = (await repo.get(key))?.filePath;
      return switch (path) {
        final p?
            when p.isNotEmpty &&
                ref.read(appFileSystemProvider).fileExistsSync(p) =>
          p,
        _ => null,
      };
    });

class DownloadHistoryNotifier extends AsyncNotifier<DownloadHistoryState> {
  @override
  Future<DownloadHistoryState> build() async {
    final repo = await ref.watch(downloadedPostRepoProvider.future);
    final posts = await repo.getAll();

    // A post whose file was deleted, or saved as something that had to be
    // thrown away, is no longer downloaded and may be downloaded again.
    late final fs = ref.read(appFileSystemProvider);
    bool onDisk(DownloadedPost post) => switch (post.filePath) {
      final path? when path.isNotEmpty => fs.fileExistsSync(path),
      _ => true,
    };

    return DownloadHistoryState(
      downloaded: {
        for (final post in posts)
          if (onDisk(post)) post.key,
      },
      pending: const {},
    );
  }

  Future<PostDownloadStatus> statusOf(DownloadedPostKey key) async =>
      (await future).statusOf(key);

  Future<void> markPending(DownloadedPostKey key) async {
    final current = await future;
    state = AsyncData(current.copyWith(pending: {...current.pending, key}));
  }

  Future<void> clearPending(DownloadedPostKey key) async {
    final current = await future;
    if (!current.pending.contains(key)) return;

    state = AsyncData(
      current.copyWith(pending: {...current.pending}..remove(key)),
    );
  }

  Future<void> markDownloaded(DownloadedPost post) async {
    final current = await future;
    final repo = await ref.read(downloadedPostRepoProvider.future);
    await repo.add(post);

    state = AsyncData(
      current.copyWith(
        downloaded: {...current.downloaded, post.key},
        pending: {...current.pending}..remove(post.key),
      ),
    );
  }

  Future<void> forget(DownloadedPostKey key) async {
    final current = await future;
    final repo = await ref.read(downloadedPostRepoProvider.future);
    await repo.remove(key);

    state = AsyncData(
      current.copyWith(
        downloaded: {...current.downloaded}..remove(key),
        pending: {...current.pending}..remove(key),
      ),
    );
  }
}

/// Progress of a post's active download: null when nothing runs, 0 while it
/// waits in the queue, and up to 1 as bytes arrive.
final postDownloadProgressProvider = Provider.autoDispose
    .family<double?, DownloadedPostKey>((ref, key) {
      final state = ref.watch(downloadTaskUpdatesProvider);

      for (final updates in state.tasks.values) {
        for (final update in updates.reversed) {
          final metadata = DownloaderMetadata.fromJsonString(
            update.task.metaData,
          );
          if (metadata.postId != key.postId ||
              metadata.siteUrl != key.siteUrl) {
            continue;
          }

          return switch (update) {
            TaskProgressUpdate(:final progress)
                when progress >= 0 && progress < 1 =>
              progress,
            TaskStatusUpdate(
              status: TaskStatus.enqueued ||
                  TaskStatus.running ||
                  TaskStatus.waitingToRetry,
            ) =>
              0,
            _ => null,
          };
        }
      }

      return null;
    });

/// The post's download that is queued or running, if any.
final postActiveDownloadProvider = Provider.autoDispose
    .family<Task?, DownloadedPostKey>((ref, key) {
      final state = ref.watch(downloadTaskUpdatesProvider);

      for (final updates in state.tasks.values) {
        for (final update in updates.reversed) {
          final metadata = DownloaderMetadata.fromJsonString(
            update.task.metaData,
          );
          if (metadata.postId != key.postId ||
              metadata.siteUrl != key.siteUrl) {
            continue;
          }

          return switch (update) {
            TaskProgressUpdate(:final progress)
                when progress >= 0 && progress < 1 =>
              update.task,
            TaskStatusUpdate(
              status: TaskStatus.enqueued ||
                  TaskStatus.running ||
                  TaskStatus.waitingToRetry,
            ) =>
              update.task,
            _ => null,
          };
        }
      }

      return null;
    });
