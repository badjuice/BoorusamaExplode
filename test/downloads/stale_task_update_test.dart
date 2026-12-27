// Package imports:
import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/download_manager/src/providers/download_task_updates_notifier.dart';

void main() {
  final task = DownloadTask(taskId: '1', url: 'https://a.b/c.jpg');

  final cases = [
    (from: TaskStatus.complete, to: TaskStatus.enqueued, stale: true),
    (from: TaskStatus.complete, to: TaskStatus.running, stale: true),
    (from: TaskStatus.failed, to: TaskStatus.enqueued, stale: false),
    (from: TaskStatus.enqueued, to: TaskStatus.complete, stale: false),
    (from: TaskStatus.running, to: TaskStatus.complete, stale: false),
  ];
  for (final c in cases) {
    test(
      '${c.stale ? "ignores" : "takes"} a ${c.to.name} update after '
      '${c.from.name}',
      () {
        expect(
          isStaleTaskUpdate(
            current: TaskStatusUpdate(task, c.from),
            next: TaskStatusUpdate(task, c.to),
          ),
          c.stale,
        );
      },
    );
  }
}
