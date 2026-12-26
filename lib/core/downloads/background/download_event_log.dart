// Project imports:
import '../../../foundation/loggers.dart';
import 'types.dart';

typedef DownloadLogLine = ({
  LogLevel level,
  String message,
  String? sensitiveMessage,
});

/// Turns downloader events into log lines: one per state change, plus one per
/// quarter of progress, so a stall shows as the last line a task reached.
class DownloadEventLog {
  DownloadEventLog({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final _queuedAt = <String, DateTime>{};
  final _startedAt = <String, DateTime>{};
  final _quarter = <String, int>{};
  final _size = <String, int>{};

  var _events = 0;

  /// Downloader events received since start, of every kind.
  int get events => _events;

  List<DownloadLogLine> describe(TaskUpdate update) {
    _events++;
    final task = update.task;
    final id = task.taskId;
    final name = task.filename;
    final host = Uri.tryParse(task.url)?.host ?? '?';

    return switch (update) {
      TaskProgressUpdate(:final progress) when progress < 0 => const [],
      TaskProgressUpdate(
        :final progress,
        :final expectedFileSize,
        :final networkSpeed,
      ) =>
        _progress(id, name, progress, expectedFileSize, networkSpeed),
      TaskStatusUpdate(:final status) => _status(update, status, name, host),
    };
  }

  List<DownloadLogLine> _progress(
    String id,
    String name,
    double progress,
    int expectedFileSize,
    double networkSpeed,
  ) {
    if (expectedFileSize > 0) _size[id] = expectedFileSize;
    final quarter = (progress.clamp(0, 1) * 4).floor().clamp(0, 3);
    final last = _quarter[id];
    if (last != null && quarter <= last) return const [];
    _quarter[id] = quarter;

    final size = _sizeText(expectedFileSize);
    final speed = networkSpeed > 0
        ? ' at ${networkSpeed.toStringAsFixed(2)} MB/s'
        : '';
    return [
      _line(
        LogLevel.info,
        last == null
            ? 'Receiving $name$size, first progress at ${(progress * 100).round()}%'
            : '$name ${quarter * 25}%$size$speed',
      ),
    ];
  }

  List<DownloadLogLine> _status(
    TaskStatusUpdate update,
    TaskStatus status,
    String name,
    String host,
  ) {
    final id = update.task.taskId;
    final url = update.task.url;
    final now = _clock();

    final waited = switch (_queuedAt[id]) {
      final t? => ', after ${_seconds(now.difference(t))} in the queue',
      null => '',
    };
    if (status == TaskStatus.enqueued) _queuedAt[id] = now;
    if (status == TaskStatus.running) _startedAt[id] = now;

    final lines = switch (status) {
      TaskStatus.enqueued => [
        _line(LogLevel.info, 'Queued $name from $host', 'Queued $name: $url'),
      ],
      TaskStatus.running => [
        _line(LogLevel.info, 'Started $name from $host$waited'),
      ],
      TaskStatus.paused => [_line(LogLevel.info, 'Paused $name')],
      TaskStatus.waitingToRetry => [
        _line(
          LogLevel.warning,
          'Waiting to retry $name from $host${_reason(update)}',
          'Waiting to retry $name: $url${_reason(update)}',
        ),
      ],
      TaskStatus.complete => [
        _line(
          LogLevel.info,
          'Completed $name from $host${_sizeText(_size[id] ?? -1)}'
          '${_took(id, now)}',
        ),
      ],
      TaskStatus.failed => [
        _line(
          LogLevel.error,
          'Failed $name from $host${_reason(update)}${_took(id, now)}',
          'Failed $name: $url ${update.exception?.description ?? ''}',
        ),
      ],
      TaskStatus.notFound => [
        _line(LogLevel.warning, 'Not found (HTTP 404) $name from $host'),
      ],
      TaskStatus.canceled => [_line(LogLevel.info, 'Canceled $name')],
    };

    if (status.isFinalState) _forget(id);
    return lines;
  }

  String _took(String id, DateTime now) => switch (_startedAt[id]) {
    final t? => ' in ${_seconds(now.difference(t))}',
    null => '',
  };

  void _forget(String id) {
    _quarter.remove(id);
    _queuedAt.remove(id);
    _startedAt.remove(id);
    _size.remove(id);
  }
}

String _reason(TaskStatusUpdate update) => switch (update.exception) {
  null => '',
  final TaskHttpException e when e.httpResponseCode > 0 =>
    ': ${e.exceptionType} HTTP ${e.httpResponseCode}',
  final e => ': ${e.exceptionType}',
};

String _sizeText(int bytes) =>
    bytes > 0 ? ', ${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB' : '';

String _seconds(Duration d) =>
    '${(d.inMilliseconds / 1000).toStringAsFixed(1)}s';

DownloadLogLine _line(
  LogLevel level,
  String message, [
  String? sensitiveMessage,
]) => (level: level, message: message, sensitiveMessage: sensitiveMessage);
