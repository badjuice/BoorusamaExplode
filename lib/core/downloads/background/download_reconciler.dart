// Package imports:
import 'package:background_downloader/background_downloader.dart';

/// Settles records left queued or running when the downloader no longer holds
/// their task, which happens when its updates never reached the app.
///
/// A record has to be missing on two checks in a row, so a task that is
/// between being recorded and being handed to the downloader is left alone.
class DownloadReconciler {
  final _missingOnce = <String>{};

  Future<List<TaskRecord>> settle({
    required Iterable<TaskRecord> records,
    required Iterable<Task> active,
    required Future<bool> Function(Task task) fileExists,
    required String interruptedMessage,
  }) async {
    final activeIds = {for (final t in active) t.taskId};
    final missing = <TaskRecord>[];

    for (final r in records) {
      final unsettled =
          !r.status.isFinalState &&
          r.status != TaskStatus.paused &&
          !activeIds.contains(r.taskId);
      if (unsettled) missing.add(r);
    }

    final missingIds = {for (final r in missing) r.taskId};
    final settled = <TaskRecord>[];
    for (final r in missing) {
      if (!_missingOnce.contains(r.taskId)) continue;
      settled.add(
        await fileExists(r.task)
            ? TaskRecord(r.task, TaskStatus.complete, 1, r.expectedFileSize)
            : TaskRecord(
                r.task,
                TaskStatus.failed,
                r.progress,
                r.expectedFileSize,
                TaskException(interruptedMessage),
              ),
      );
    }

    _missingOnce
      ..clear()
      ..addAll(missingIds.difference({for (final r in settled) r.taskId}));
    return settled;
  }
}
