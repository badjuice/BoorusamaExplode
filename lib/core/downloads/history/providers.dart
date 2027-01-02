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
                await ref.read(appFileSystemProvider).fileExists(p) =>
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
    // Checked off the UI thread and in batches: a library of thousands of
    // files on shared storage took seconds of blocking stat calls, long
    // enough for Android to report the app as not responding.
    final fs = ref.read(appFileSystemProvider);
    Future<bool> onDisk(DownloadedPost post) async => switch (post.filePath) {
      final path? when path.isNotEmpty => fs.fileExists(path),
      _ => true,
    };
    final downloaded = <DownloadedPostKey>{};
    for (var i = 0; i < posts.length; i += 64) {
      final batch = posts.skip(i).take(64).toList();
      final present = await Future.wait(batch.map(onDisk));
      for (final (j, post) in batch.indexed) {
        if (present[j]) downloaded.add(post.key);
      }
    }

    return DownloadHistoryState(downloaded: downloaded, pending: const {});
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

typedef _ActiveDownload = ({double progress, Task task});

/// Each post's queued or running download, worked out once per change of the
/// download list. Grid tiles watch only their own entry, so one post's
/// progress doesn't make every visible tile scan every task.
final _activeDownloadsProvider =
    Provider<Map<DownloadedPostKey, _ActiveDownload?>>((ref) {
      final state = ref.watch(downloadTaskUpdatesProvider);
      final byPost = <DownloadedPostKey, _ActiveDownload?>{};

      for (final updates in state.tasks.values) {
        for (final update in updates.reversed) {
          final metadata = DownloaderMetadata.fromJsonString(
            update.task.metaData,
          );
          final (siteUrl, postId) = (metadata.siteUrl, metadata.postId);
          if (siteUrl == null || postId == null) continue;

          // The newest update of a post decides, as before.
          byPost.putIfAbsent(
            (siteUrl: siteUrl, postId: postId),
            () => switch (update) {
              TaskProgressUpdate(:final progress)
                  when progress >= 0 && progress < 1 =>
                (progress: progress, task: update.task),
              TaskStatusUpdate(
                status: TaskStatus.enqueued ||
                    TaskStatus.running ||
                    TaskStatus.waitingToRetry,
              ) =>
                (progress: 0.0, task: update.task),
              _ => null,
            },
          );
        }
      }

      return byPost;
    });

/// Progress of a post's active download: null when nothing runs, 0 while it
/// waits in the queue, and up to 1 as bytes arrive.
final postDownloadProgressProvider = Provider.autoDispose
    .family<double?, DownloadedPostKey>(
      (ref, key) => ref.watch(
        _activeDownloadsProvider.select((m) => m[key]?.progress),
      ),
    );

/// The post's download that is queued or running, if any.
final postActiveDownloadProvider = Provider.autoDispose
    .family<Task?, DownloadedPostKey>(
      (ref, key) => ref.watch(
        _activeDownloadsProvider.select((m) => m[key]?.task),
      ),
    );
