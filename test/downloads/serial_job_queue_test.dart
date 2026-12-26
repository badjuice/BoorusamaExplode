// Dart imports:
import 'dart:async';

// Package imports:
import 'package:background_downloader/src/queue/serial_job_queue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a job that never finishes no longer holds up the next ones', () async {
    final timedOut = <int>[];
    final queue = SerialJobQueue<int, int>(
      (n) => n == 0 ? Completer<int>().future : Future.value(n * 10),
      jobTimeout: const Duration(milliseconds: 50),
      onTimeout: timedOut.add,
    );

    final stuck = queue.add(0);
    final next = queue.add(1);

    await expectLater(stuck, throwsA(isA<TimeoutException>()));
    expect(await next, 10);
    expect(timedOut, [0]);
  });
}
