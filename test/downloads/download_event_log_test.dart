// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/downloads/background/download_event_log.dart';
import 'package:boorusama/core/downloads/background/types.dart';
import 'package:boorusama/foundation/loggers.dart';

void main() {
  final task = DownloadTask(
    url: 'https://realbooru.com/images/aa/bb/file.jpeg',
    filename: 'file.jpeg',
  );

  List<String> messages(DownloadEventLog log, List<TaskUpdate> updates) => [
    for (final u in updates)
      for (final line in log.describe(u)) line.message,
  ];

  test('a download logs queue, start, each quarter and completion once', () {
    var now = DateTime(2026, 12, 26, 10);
    final log = DownloadEventLog(clock: () => now);

    final lines = [
      ...messages(log, [TaskStatusUpdate(task, TaskStatus.enqueued)]),
      ...(() {
        now = now.add(const Duration(seconds: 2));
        return messages(log, [TaskStatusUpdate(task, TaskStatus.running)]);
      })(),
      ...messages(log, [
        for (final p in [0.0, 0.1, 0.3, 0.31, 0.55, 0.8, 0.99])
          TaskProgressUpdate(task, p, 2 * 1024 * 1024, 1.5),
      ]),
      ...(() {
        now = now.add(const Duration(seconds: 3));
        return messages(log, [TaskStatusUpdate(task, TaskStatus.complete)]);
      })(),
    ];

    expect(lines, [
      'Queued file.jpeg from realbooru.com',
      'Started file.jpeg from realbooru.com, after 2.0s in the queue',
      'Receiving file.jpeg, 2.00 MB, first progress at 0%',
      'file.jpeg 25%, 2.00 MB at 1.50 MB/s',
      'file.jpeg 50%, 2.00 MB at 1.50 MB/s',
      'file.jpeg 75%, 2.00 MB at 1.50 MB/s',
      'Completed file.jpeg from realbooru.com, 2.00 MB in 3.0s',
    ]);
  });

  test('a failure is logged as an error with the HTTP code', () {
    final log = DownloadEventLog();
    final lines = log.describe(
      TaskStatusUpdate(
        task,
        TaskStatus.failed,
        TaskHttpException('busy', 503),
      ),
    );

    expect(lines.single.level, LogLevel.error);
    expect(lines.single.message, contains('HTTP 503'));
  });

  test('progress codes for final states are not logged as progress', () {
    final log = DownloadEventLog();

    expect(log.describe(TaskProgressUpdate(task, -1)), isEmpty);
  });
}
