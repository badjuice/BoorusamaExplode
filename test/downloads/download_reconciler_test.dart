// Package imports:
import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/downloads/background/download_reconciler.dart';

void main() {
  final saved = DownloadTask(url: 'https://a.test/1.mp4', taskId: 'saved');
  final lost = DownloadTask(url: 'https://a.test/2.mp4', taskId: 'lost');
  final held = DownloadTask(url: 'https://a.test/3.mp4', taskId: 'held');

  final records = [
    for (final t in [saved, lost, held])
      TaskRecord(t, TaskStatus.enqueued, 0, -1),
  ];

  Future<List<TaskRecord>> check(DownloadReconciler r) => r.settle(
    records: records,
    active: [held],
    fileExists: (task) async => task.taskId == 'saved',
    interruptedMessage: 'interrupted',
  );

  test('leaves records alone the first time they are missing', () async {
    expect(await check(DownloadReconciler()), isEmpty);
  });

  test(
    'marks records missing twice as complete when the file is on disk and '
    'failed otherwise, and keeps tasks the downloader still holds',
    () async {
      final reconciler = DownloadReconciler();
      await check(reconciler);
      final settled = {
        for (final r in await check(reconciler)) r.taskId: r.status,
      };

      expect(settled, {
        'saved': TaskStatus.complete,
        'lost': TaskStatus.failed,
      });
    },
  );
}
