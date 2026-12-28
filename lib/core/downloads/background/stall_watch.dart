// Package imports:
import 'package:clock/clock.dart';

/// How long a running download may go without progress before it is
/// restarted. The downloader reports progress every few seconds while bytes
/// arrive, so a gap this long means the connection is stuck.
const kStallLimit = Duration(minutes: 2);

/// Times a stuck download is restarted before it is left alone.
const kMaxStallRestarts = 3;

/// Tracks when each running download last moved, to find the stuck ones.
class StallWatch {
  StallWatch({this.limit = kStallLimit, this.maxRestarts = kMaxStallRestarts});

  final Duration limit;
  final int maxRestarts;
  final _lastMoved = <String, DateTime>{};
  final _restarts = <String, int>{};

  /// A running status or a progress report: the download is alive now.
  void moved(String taskId) => _lastMoved[taskId] = clock.now();

  /// Paused, waiting or finished: not expected to move until it runs again.
  void stopped(String taskId) => _lastMoved.remove(taskId);

  void finished(String taskId) {
    _lastMoved.remove(taskId);
    _restarts.remove(taskId);
  }

  /// Downloads that haven't moved within [limit] and may be restarted
  /// again. Each is counted as restarted and stops being watched until it
  /// reports again.
  List<String> takeStalled() {
    final cutoff = clock.now().subtract(limit);
    final stalled = [
      for (final MapEntry(key: id, value: at) in _lastMoved.entries)
        if (at.isBefore(cutoff) && (_restarts[id] ?? 0) < maxRestarts) id,
    ];
    for (final id in stalled) {
      _lastMoved.remove(id);
      _restarts[id] = (_restarts[id] ?? 0) + 1;
    }
    return stalled;
  }
}
