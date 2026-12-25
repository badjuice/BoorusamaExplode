// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/debug/src/data/persistent_log_store.dart';
import 'package:boorusama/core/debug/src/types/log_data.dart';
import 'package:boorusama/foundation/loggers.dart';

LogData _entry(int i, {LogLevel level = LogLevel.info, String? sensitive}) =>
    LogData(
      dateTime: DateTime(2026, 12, 25, 10, 0, i),
      serviceName: 'Download',
      safeMessage: 'entry $i',
      sensitiveMessage: sensitive,
      level: level,
    );

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('logs_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('saved entries are read back by a later session', () {
    PersistentLogStore(dir.path, limitBytes: 1 << 20)
      ..append(_entry(1))
      ..append(_entry(2, level: LogLevel.error, sensitive: 'url'))
      ..flush();

    final read = PersistentLogStore(dir.path, limitBytes: 1 << 20).readAll();

    expect(read.map((e) => e.safeMessage), ['entry 1', 'entry 2']);
    expect(read.last.level, LogLevel.error);
    expect(read.last.sensitiveMessage, 'url');
  });

  test('saved logs stay under the limit and keep the newest entries', () {
    final store = PersistentLogStore(dir.path, limitBytes: 4096);
    for (var i = 0; i < 500; i++) {
      store
        ..append(_entry(i % 60))
        ..flush();
    }

    expect(store.sizeBytes, lessThanOrEqualTo(4096));
    expect(store.readAll().last.safeMessage, 'entry ${499 % 60}');
  });

  test('a line cut short by a crash is skipped', () {
    File('${dir.path}/current.log').writeAsStringSync(
      '${encodeLogLine(_entry(1))}\n{"t":"2026-12-25T10:00',
    );

    final read = PersistentLogStore(dir.path, limitBytes: 1 << 20).readAll();

    expect(read.map((e) => e.safeMessage), ['entry 1']);
  });

  test('turning saved logs off deletes them and stops saving', () {
    final store = PersistentLogStore(dir.path, limitBytes: 1 << 20)
      ..append(_entry(1))
      ..flush()
      ..setLimit(0)
      ..append(_entry(2))
      ..flush();

    expect(store.readAll(), isEmpty);
  });
}
