// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../downloads/background/types.dart';
import '../../../settings/providers.dart';
import '../types/download_task_update.dart';
import '../types/preparing_task.dart';
import 'download_task_updates_notifier.dart';

final allDownloadsPausedProvider =
    NotifierProvider<AllDownloadsPausedNotifier, bool>(
      AllDownloadsPausedNotifier.new,
    );

/// Pauses or resumes every download at once. While paused, the download
/// queue holds back queued downloads, so nothing new starts until resumed.
class AllDownloadsPausedNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(settingsProvider.select((s) => s.downloadsPaused));

  Future<void> toggle() => state ? resumeAll() : pauseAll();

  Future<void> pauseAll() async {
    await _save(true);
    final running = runningDownloads(
      ref.read(downloadTaskUpdatesProvider).tasks.values.expand((u) => u),
    );
    if (running.isEmpty) return;
    await FileDownloader().pauseAll(tasks: running);
  }

  Future<void> resumeAll() async {
    await _save(false);
    await FileDownloader().resumeAll();
  }

  Future<void> _save(bool paused) => ref
      .read(settingsNotifierProvider.notifier)
      .updateSettings(
        ref.read(settingsProvider).copyWith(downloadsPaused: paused),
      );
}

/// Downloads that are transferring now: they report progress, or running
/// before their first progress update. Queued ones are left out, since
/// pausing a download that never started leaves nothing to resume from.
List<DownloadTask> runningDownloads(Iterable<TaskUpdate> updates) => [
  for (final u in updates)
    if (u
        case TaskProgressUpdate(
              task: final DownloadTask task,
            ) ||
            TaskStatusUpdate(
              status: TaskStatus.running,
              task: final DownloadTask task,
            )
        when !isPreparingTask(task))
      task,
];
