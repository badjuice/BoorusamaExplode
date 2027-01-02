// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';

void main() {
  final cases = [
    (
      name: 'shows a lone toast as it is',
      shown: [(showing: false, message: 'Saved')],
      label: 'Saved',
    ),
    (
      name: 'counts the same message repeated while on screen',
      shown: [
        (showing: false, message: 'Download started'),
        (showing: true, message: 'Download started'),
        (showing: true, message: 'Download started'),
      ],
      label: 'Download started (×3)',
    ),
    (
      name: 'shows the latest of different messages with how many came before',
      shown: [
        (showing: false, message: 'Download failed: a.mp4'),
        (showing: true, message: 'Download failed: b.mp4'),
        (showing: true, message: 'Download failed: c.mp4'),
      ],
      label: 'Download failed: c.mp4 (+2 more)',
    ),
    (
      name: 'starts counting again once the last toast has gone',
      shown: [
        (showing: false, message: 'Download started'),
        (showing: true, message: 'Download started'),
        (showing: false, message: 'Download started'),
      ],
      label: 'Download started',
    ),
  ];

  for (final c in cases) {
    test(c.name, () {
      final burst = ToastBurst();
      late String label;
      for (final s in c.shown) {
        label = burst.label(s.message, previousShowing: s.showing);
      }
      expect(label, c.label);
    });
  }
}
