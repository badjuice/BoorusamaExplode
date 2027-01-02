// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/posts/details/src/types/gif_frames.dart';

void main() {
  final widthCases = [
    (w: 500, h: 500, frames: 10, max: null, expected: 500),
    (w: 4000, h: 4000, frames: 100, max: null, expected: 501),
    (w: 4000, h: 4000, frames: 100, max: 400, expected: 400),
    (w: 4000, h: 4000, frames: 20000, max: null, expected: null),
    (w: 500, h: 500, frames: 1, max: null, expected: null),
  ];
  for (final c in widthCases) {
    test(
      'decodes a ${c.w}x${c.h} GIF of ${c.frames} frames at ${c.expected}',
      () {
        expect(
          gifFrameWidth(
            width: c.w,
            height: c.h,
            frameCount: c.frames,
            maxWidth: c.max,
          ),
          c.expected,
        );
      },
    );
  }

  test('plays near-zero frame delays at 100 ms', () {
    expect(gifFrameDuration(Duration.zero), const Duration(milliseconds: 100));
    expect(
      gifFrameDuration(const Duration(milliseconds: 40)),
      const Duration(milliseconds: 40),
    );
  });

  final starts = [0, 100, 250].map((ms) => Duration(milliseconds: ms)).toList();
  final frameCases = [
    (ms: 0, frame: 0),
    (ms: 99, frame: 0),
    (ms: 100, frame: 1),
    (ms: 900, frame: 2),
  ];
  for (final c in frameCases) {
    test('shows frame ${c.frame} at ${c.ms} ms', () {
      expect(gifFrameAt(starts, Duration(milliseconds: c.ms)), c.frame);
    });
  }
}
