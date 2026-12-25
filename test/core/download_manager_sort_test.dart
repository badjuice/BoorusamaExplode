// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/download_manager/src/providers/internal_providers.dart';
import 'package:boorusama/core/downloads/background/types.dart';

TaskStatusUpdate _task(String id, DateTime created) => TaskStatusUpdate(
  DownloadTask(taskId: id, url: 'https://e.com/$id', creationTime: created),
  TaskStatus.complete,
);

void main() {
  final t0 = DateTime(2026, 12, 25, 10);
  final t1 = DateTime(2026, 12, 25, 11);
  final tasks = [_task('b', t1), _task('a1', t0), _task('a2', t0)];

  final cases = [
    (newestFirst: false, order: ['a1', 'a2', 'b']),
    (newestFirst: true, order: ['b', 'a1', 'a2']),
  ];

  for (final c in cases) {
    test(
      'lists downloads ${c.newestFirst ? 'newest' : 'oldest'} first and '
      'keeps same-time downloads in their order',
      () {
        final sorted = sortTaskUpdatesByDate(
          tasks,
          newestFirst: c.newestFirst,
        );

        expect(sorted.map((u) => u.task.taskId), c.order);
      },
    );
  }
}
