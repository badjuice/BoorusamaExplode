// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/posts/details/src/widgets/video_controls.dart';

void main() {
  const minute = Duration(minutes: 1);

  final cases = [
    (
      name: 'shows the saved pieces by their share of the file',
      saved: [(0.0, 0.5)],
      buffered: const Duration(seconds: 10),
      expected: [(Duration.zero, const Duration(seconds: 30))],
    ),
    (
      name: 'falls back to the player buffer when nothing is known as saved',
      saved: <(double, double)>[],
      buffered: const Duration(seconds: 10),
      expected: [(Duration.zero, const Duration(seconds: 10))],
    ),
    (
      name: 'shows nothing when neither is known',
      saved: <(double, double)>[],
      buffered: Duration.zero,
      expected: <(Duration, Duration)>[],
    ),
  ];

  for (final c in cases) {
    test(c.name, () {
      final ranges = loadedRanges(
        duration: minute,
        saved: c.saved,
        buffered: c.buffered,
      );

      expect([for (final r in ranges) (r.start, r.end)], c.expected);
    });
  }
}
