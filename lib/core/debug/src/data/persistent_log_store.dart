// Dart imports:
import 'dart:async';
import 'dart:convert';
import 'dart:io';

// Package imports:
import 'package:path/path.dart' as p;

// Project imports:
import '../../../../foundation/loggers/logger.dart';
import '../types/log_data.dart';

/// Keeps log entries on disk between app sessions.
///
/// Entries go to `current.log` as JSON lines. When it reaches half of the
/// limit it becomes `previous.log`, which replaces the older one, so both
/// files together stay under the limit.
class PersistentLogStore {
  PersistentLogStore(this.directory, {required int limitBytes})
    : _limitBytes = limitBytes;

  final String directory;
  int _limitBytes;
  final _pending = StringBuffer();
  Timer? _flushTimer;

  File get _current => File(p.join(directory, 'current.log'));
  File get _previous => File(p.join(directory, 'previous.log'));

  int get limitBytes => _limitBytes;
  bool get enabled => _limitBytes > 0;

  int get sizeBytes => [
    _previous,
    _current,
  ].where((f) => f.existsSync()).fold(0, (sum, f) => sum + f.lengthSync());

  List<LogData> readAll() => [
    for (final file in [_previous, _current])
      if (file.existsSync())
        for (final line in file.readAsLinesSync()) ?decodeLogLine(line),
  ];

  void append(LogData entry) {
    if (!enabled) return;
    _pending.writeln(encodeLogLine(entry));
    if (entry.level.priority >= LogLevel.warning.priority) {
      flush();
    } else {
      _flushTimer ??= Timer(const Duration(seconds: 2), flush);
    }
  }

  void flush() {
    _flushTimer?.cancel();
    _flushTimer = null;
    if (_pending.isEmpty || !enabled) return;

    try {
      Directory(directory).createSync(recursive: true);
      _current.writeAsStringSync(
        _pending.toString(),
        mode: FileMode.append,
        flush: true,
      );
      _pending.clear();
      if (_current.lengthSync() >= _limitBytes ~/ 2) {
        _current.renameSync(_previous.path);
      }
    } on FileSystemException {
      // Logging must never take the app down; drop what could not be saved.
      _pending.clear();
    }
  }

  void setLimit(int bytes) {
    _limitBytes = bytes;
    if (bytes <= 0) {
      clear();
    } else if (sizeBytes > bytes) {
      _deleteIfExists(_previous);
    }
  }

  /// Rewrites the saved logs with [entries], newest last.
  void replaceAll(Iterable<LogData> entries) {
    clear();
    entries.forEach(append);
    flush();
  }

  void clear() {
    _flushTimer?.cancel();
    _flushTimer = null;
    _pending.clear();
    _deleteIfExists(_previous);
    _deleteIfExists(_current);
  }

  void _deleteIfExists(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException {
      // Left for the next rotation.
    }
  }
}

String encodeLogLine(LogData entry) => jsonEncode({
  't': entry.dateTime.toIso8601String(),
  'l': entry.level.name,
  's': entry.serviceName,
  'm': entry.safeMessage,
  'x': ?entry.sensitiveMessage,
});

LogData? decodeLogLine(String line) {
  try {
    return switch (jsonDecode(line)) {
      {
            't': final String time,
            'l': final String level,
            's': final String service,
            'm': final String message,
          } &&
          final json =>
        LogData(
          dateTime: DateTime.tryParse(time) ?? DateTime.now(),
          serviceName: service,
          safeMessage: message,
          sensitiveMessage: json['x'] is String ? json['x'] as String : null,
          level: LogLevel.values.firstWhere(
            (l) => l.name == level,
            orElse: () => LogLevel.info,
          ),
        ),
      _ => null,
    };
  } on FormatException {
    // A line cut short by a crash.
    return null;
  }
}
