// Package imports:
import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/download_manager/types.dart';
import 'package:boorusama/core/downloads/downloader/src/providers/site_lookup_gate.dart';

void main() {
  group('busy backoff', () {
    final cases = [
      (attempt: 0, asked: Duration.zero, seconds: 15),
      (attempt: 2, asked: Duration.zero, seconds: 60),
      (attempt: 9, asked: Duration.zero, seconds: 300),
      (attempt: 0, asked: const Duration(seconds: 90), seconds: 90),
    ];
    for (final c in cases) {
      test(
        'waits ${c.seconds}s on attempt ${c.attempt} when the site asks for '
        '${c.asked.inSeconds}s',
        () => expect(busyBackoff(c.attempt, c.asked).inSeconds, c.seconds),
      );
    }
  });

  group('retry-after header', () {
    final cases = [
      (value: '120', seconds: 120),
      (value: ' 5 ', seconds: 5),
      (value: 'Wed, 21 Oct 2015 07:28:00 GMT', seconds: null),
      (value: null, seconds: null),
    ];
    for (final c in cases) {
      test('reads "${c.value}" as ${c.seconds} seconds', () {
        expect(parseRetryAfter(c.value)?.inSeconds, c.seconds);
      });
    }
  });

  test('runs no more lookups at once than it has slots', () async {
    final gate = SiteLookupGate();
    var running = 0;
    var most = 0;
    Future<void> lookup() async {
      running++;
      if (running > most) most = running;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      running--;
    }

    await Future.wait([
      for (var i = 0; i < 8; i++)
        gate.run(lookup, slots: 2, spacing: Duration.zero),
    ]);

    expect(most, 2);
  });

  test('starts no lookup while paused and runs it once resumed', () async {
    final pause = LookupPause()..pause();
    final gate = SiteLookupGate(pause: pause);
    var ran = false;

    final done = gate.run(
      () async => ran = true,
      slots: 1,
      spacing: Duration.zero,
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(ran, isFalse);

    pause.resume();
    await done;
    expect(ran, isTrue);
  });

  test('gives up on errors that are not busy answers', () async {
    final gate = SiteLookupGate();
    var calls = 0;

    await expectLater(
      gate.run<void>(
        () {
          calls++;
          throw StateError('broken');
        },
        slots: 1,
        spacing: Duration.zero,
      ),
      throwsStateError,
    );
    expect(calls, 1);
  });

  group('placeholder lookup', () {
    final cases = [
      (
        task: preparingDownloadTask(
          siteUrl: 'https://rule34.xxx/',
          postId: 19768079,
          group: 'default',
          metaData: '',
          pageUrl: 'https://rule34.xxx/thumb.jpg',
        ),
        expected: (siteUrl: 'https://rule34.xxx/', postId: 19768079),
      ),
      (
        task: DownloadTask(taskId: '42', url: 'https://a.b/c.jpg'),
        expected: null,
      ),
    ];
    for (final c in cases) {
      test('finds ${c.expected} for task ${c.task.taskId}', () {
        expect(preparingLookupOf(c.task), c.expected);
      });
    }
  });
}
