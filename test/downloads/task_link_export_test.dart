// Package imports:
import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/download_manager/src/data/task_link_export.dart';
import 'package:boorusama/core/download_manager/src/types/download_filter.dart';

void main() {
  final task = DownloadTask(url: 'https://example.com/a.jpg');

  test('failed links carry the error after the link', () {
    final text = formatTaskLinks(
      [
        (
          DownloadFilter.failed,
          'Failed',
          [
            TaskStatusUpdate(
              task,
              TaskStatus.failed,
              TaskHttpException('<html>busy</html>', 503),
            ),
          ],
        ),
      ],
      (_, _) => null,
    );

    expect(
      text,
      '# Failed (1)\nhttps://example.com/a.jpg  # TaskHttpException HTTP 503',
    );
  });

  test('links without an error stay bare', () {
    final text = formatTaskLinks(
      [
        (
          DownloadFilter.completed,
          'Completed',
          [TaskStatusUpdate(task, TaskStatus.complete)],
        ),
      ],
      (_, _) => null,
    );

    expect(text, '# Completed (1)\nhttps://example.com/a.jpg');
  });

  test('plain error text is kept, cut to one line', () {
    final reason = failureReason(
      TaskStatusUpdate(
        task,
        TaskStatus.failed,
        TaskConnectionException('Connection reset\nmore'),
      ),
    );

    expect(reason, 'TaskConnectionException: Connection reset');
  });
}
