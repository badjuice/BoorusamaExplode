// Package imports:
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/downloads/background/stall_watch.dart';

void main() {
  final start = DateTime(2026, 12, 28, 12);

  List<String> stalledAfter(StallWatch watch, Duration elapsed) =>
      withClock(Clock.fixed(start.add(elapsed)), watch.takeStalled);

  void at(Duration elapsed, void Function() action) =>
      withClock(Clock.fixed(start.add(elapsed)), action);

  final cases = [
    (elapsed: const Duration(minutes: 1), stalled: <String>[]),
    (elapsed: const Duration(minutes: 3), stalled: ['a']),
  ];
  for (final c in cases) {
    test(
      'reports ${c.stalled.length} stuck downloads after '
      '${c.elapsed.inMinutes} minutes without progress',
      () {
        final watch = StallWatch();
        at(Duration.zero, () => watch.moved('a'));

        expect(stalledAfter(watch, c.elapsed), c.stalled);
      },
    );
  }

  test('does not report a download that kept moving', () {
    final watch = StallWatch();
    at(Duration.zero, () => watch.moved('a'));
    at(const Duration(minutes: 2), () => watch.moved('a'));

    expect(stalledAfter(watch, const Duration(minutes: 3)), isEmpty);
  });

  test('does not report a paused download', () {
    final watch = StallWatch()..moved('a');
    watch.stopped('a');

    expect(stalledAfter(watch, const Duration(minutes: 10)), isEmpty);
  });

  test('reports a stuck download once until it moves again', () {
    final watch = StallWatch();
    at(Duration.zero, () => watch.moved('a'));

    expect(stalledAfter(watch, const Duration(minutes: 3)), ['a']);
    expect(stalledAfter(watch, const Duration(minutes: 6)), isEmpty);
  });

  test('gives up on a download after the restart limit', () {
    final watch = StallWatch(maxRestarts: 2);
    final reports = <List<String>>[];
    for (var i = 0; i < 3; i++) {
      at(Duration(minutes: i * 10), () => watch.moved('a'));
      reports.add(stalledAfter(watch, Duration(minutes: i * 10 + 3)));
    }

    expect(reports, [
      ['a'],
      ['a'],
      <String>[],
    ]);
  });
}
