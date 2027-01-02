// Dart imports:
import 'dart:async';

/// Notices when the UI thread was kept busy. On Android it is also the main
/// thread, and a few seconds there is what Android reports as the app not
/// responding, so each stall is worth a log line.
class UiStallWatch {
  UiStallWatch({
    required this.onStall,
    this.tick = const Duration(milliseconds: 500),
    this.threshold = const Duration(seconds: 2),
  });

  final void Function(Duration busy) onStall;
  final Duration tick;
  final Duration threshold;

  Timer? _timer;
  final _clock = Stopwatch();

  void start() {
    _clock
      ..reset()
      ..start();
    _timer = Timer.periodic(tick, (_) {
      final late = _clock.elapsed - tick;
      _clock.reset();
      if (late >= threshold) onStall(late);
    });
  }

  void stop() {
    _timer?.cancel();
    _clock.stop();
  }
}
