// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';

void main() {
  const visible = Duration(seconds: 2);

  final cases = [
    (
      name: 'shows a lone toast as it is',
      shown: [(at: 0, message: 'Saved')],
      label: 'Saved',
    ),
    (
      name: 'counts the same message repeated while on screen',
      shown: [
        (at: 0, message: 'Download started'),
        (at: 500, message: 'Download started'),
        (at: 900, message: 'Download started'),
      ],
      label: 'Download started (×3)',
    ),
    (
      name: 'shows the latest of different messages with how many came before',
      shown: [
        (at: 0, message: 'Download failed: a.mp4'),
        (at: 300, message: 'Download failed: b.mp4'),
        (at: 600, message: 'Download failed: c.mp4'),
      ],
      label: 'Download failed: c.mp4 (+2 more)',
    ),
    (
      name: 'starts counting again once the last toast has gone',
      shown: [
        (at: 0, message: 'Download started'),
        (at: 500, message: 'Download started'),
        (at: 3000, message: 'Download started'),
      ],
      label: 'Download started',
    ),
    (
      name: 'starts counting again when the clock goes back',
      shown: [
        (at: 5000, message: 'Download failed: a.mp4'),
        (at: 0, message: 'Download failed: b.mp4'),
      ],
      label: 'Download failed: b.mp4',
    ),
  ];

  for (final c in cases) {
    test(c.name, () {
      var now = DateTime(2027);
      final burst = ToastBurst(now: () => now);
      late String label;
      for (final s in c.shown) {
        now = DateTime(2027).add(Duration(milliseconds: s.at));
        label = burst.label(s.message, visible);
      }
      expect(label, c.label);
    });
  }
}
