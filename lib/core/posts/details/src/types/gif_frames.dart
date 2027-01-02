// Dart imports:
import 'dart:math' as math;

/// Width to decode a GIF's frames at so all of them fit in [budgetBytes],
/// or null when even [minWidth] wouldn't fit or there's nothing to seek.
int? gifFrameWidth({
  required int width,
  required int height,
  required int frameCount,
  int budgetBytes = 96 * 1024 * 1024,
  int minWidth = 160,
  int? maxWidth,
}) {
  if (width <= 0 || height <= 0 || frameCount < 2) return null;

  final perPixel = frameCount * 4;
  final fitPixels = budgetBytes / perPixel;
  final aspect = height / width;
  var target = math.sqrt(fitPixels / aspect).floor();
  if (target > width) target = width;
  if (maxWidth case final m? when target > m) target = m;

  return target < minWidth && target < width ? null : target;
}

/// Browsers play frames shorter than 20 ms at 100 ms; GIFs are made for that.
Duration gifFrameDuration(Duration d) =>
    d.inMilliseconds < 20 ? const Duration(milliseconds: 100) : d;

/// Index of the frame shown at [position], given each frame's start time.
int gifFrameAt(List<Duration> starts, Duration position) {
  var lo = 0;
  var hi = starts.length - 1;
  while (lo < hi) {
    final mid = (lo + hi + 1) >> 1;
    if (starts[mid] <= position) {
      lo = mid;
    } else {
      hi = mid - 1;
    }
  }
  return lo;
}
