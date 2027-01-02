// Riverpod owns this controller and closes it from the provider's onDispose.
// ignore_for_file: close_sinks

// Dart imports:
import 'dart:async';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../downloads/background/types.dart';
import '../data/file_downloader_task_client.dart';
import '../types/download_task_update.dart';

final downloadTaskUpdatesProvider =
    NotifierProvider<DownloadTaskUpdatesNotifier, DownloadTaskUpdateState>(
      DownloadTaskUpdatesNotifier.new,
    );

/// False until the saved downloads have been read back after launch.
final downloadsRestoredProvider =
    NotifierProvider<DownloadsRestoredNotifier, bool>(
      DownloadsRestoredNotifier.new,
    );

class DownloadsRestoredNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void markRestored() => state = true;
}

final downloadTaskStreamControllerProvider =
    Provider<StreamController<TaskUpdate>>((ref) {
      final controller = StreamController<TaskUpdate>.broadcast();

      ref.onDispose(() {
        unawaited(controller.close());
      });

      return controller;
    });

final downloadTaskStreamProvider = StreamProvider<TaskUpdate>((ref) {
  final controller = ref.watch(downloadTaskStreamControllerProvider);
  return controller.stream;
});

final downloadTaskEventIngressProvider = Provider<DownloadTaskEventIngress>(
  (ref) => DownloadTaskEventIngress(
    updateSnapshot: (update) =>
        ref.read(downloadTaskUpdatesProvider.notifier).addOrUpdate(update),
    publishStream: (update) =>
        ref.read(downloadTaskStreamControllerProvider).add(update),
  ),
  name: 'downloadTaskEventIngressProvider',
);

final taskFileSizeResolverProvider = FutureProvider.autoDispose
    .family<int, Task>((ref, task) {
      return ref.watch(downloadTaskClientProvider).fileSize(task);
    });

/// Publishes each platform event to both the retained snapshot and the stream.
/// The provider owns the broadcast controller; this ingress only writes to it.
final class DownloadTaskEventIngress {
  const DownloadTaskEventIngress({
    required void Function(TaskUpdate update) updateSnapshot,
    required void Function(TaskUpdate update) publishStream,
  }) : _updateSnapshot = updateSnapshot,
       _publishStream = publishStream;

  final void Function(TaskUpdate update) _updateSnapshot;
  final void Function(TaskUpdate update) _publishStream;

  void publish(TaskUpdate update) {
    _updateSnapshot(update);
    _publishStream(update);
  }
}

/// Status updates can be published after later progress updates because
/// their handling awaits sidecar and protection work. A retry always starts
/// with a fresh enqueued status, so these never hide a real transition.
bool isStaleTaskUpdate({
  required TaskUpdate current,
  required TaskUpdate next,
}) => switch ((current, next)) {
  (TaskStatusUpdate(:final status), TaskProgressUpdate()) =>
    status.isFinalState,
  (
    TaskProgressUpdate(),
    TaskStatusUpdate(status: TaskStatus.enqueued || TaskStatus.running),
  ) =>
    true,
  // A finished download only starts over through a retry, which first marks
  // it failed; a late enqueued or running update must not undo the finish.
  (
    TaskStatusUpdate(status: TaskStatus.complete),
    TaskStatusUpdate(status: TaskStatus.enqueued || TaskStatus.running),
  ) =>
    true,
  _ => false,
};

extension TaskX on Task {
  bool get isDefaultGroup => group == FileDownloader.defaultGroup;
}

class DownloadTaskUpdatesNotifier extends Notifier<DownloadTaskUpdateState> {
  @override
  DownloadTaskUpdateState build() {
    return const DownloadTaskUpdateState(
      tasks: {},
    );
  }

  void clear(
    String group, {
    void Function()? onFailed,
  }) {
    final newState = state.clear(group);

    if (newState != null) {
      state = newState;
    } else {
      onFailed?.call();
    }
  }

  /// Whether the manager lists the task with [taskId] in any group.
  bool lists(String taskId) => state.tasks.values.any(
    (updates) => updates.any((u) => u.task.taskId == taskId),
  );

  /// Listed downloads the manager still shows as waiting or running.
  List<Task> unfinished() => [
    for (final updates in state.tasks.values)
      for (final u in updates)
        if (switch (u) {
          TaskStatusUpdate(:final status) => !status.isFinalState,
          _ => true,
        })
          u.task,
  ];

  /// Adds persisted updates without overwriting tasks already reported live.
  void restore(Iterable<TaskUpdate> updates) {
    final tasks = {
      for (final MapEntry(:key, :value) in state.tasks.entries) key: [...value],
    };

    final listed = {
      for (final MapEntry(:key, :value) in tasks.entries)
        key: {for (final u in value) u.task.taskId},
    };
    for (final update in updates) {
      final group = update.task.group;
      if (!(listed[group] ??= {}).add(update.task.taskId)) continue;
      (tasks[group] ??= []).add(update);
    }

    state = DownloadTaskUpdateState(tasks: tasks);
  }

  /// Removes the matching updates of [group] and returns their task ids.
  List<String> removeWhere(String group, bool Function(TaskUpdate) test) {
    final updates = [...?state.tasks[group]];
    final removed = [
      for (final u in updates)
        if (test(u)) u.task.taskId,
    ];
    if (removed.isEmpty) return removed;

    state = state.updateWith(group, [
      for (final u in updates)
        if (!test(u)) u,
    ]);

    return removed;
  }

  void addOrUpdate(TaskUpdate update) {
    final totalTasks = state.tasks;
    final group = update.task.group;

    final updates = [...?totalTasks[group]];

    final index = updates.indexWhere((element) => element.task == update.task);

    if (index == -1) {
      updates.add(update);
    } else if (isStaleTaskUpdate(current: updates[index], next: update)) {
      return;
    } else {
      updates[index] = update;
    }

    state = state.updateWith(group, updates);
  }
}
