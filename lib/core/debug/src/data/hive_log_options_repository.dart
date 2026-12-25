// Package imports:
import 'package:hive_ce/hive.dart';

// Project imports:
import '../types/log_options.dart';
import '../types/log_options_repository.dart';

const _redactSensitiveDetailsKey = 'redact_sensitive_details';
const _storageLimitMbKey = 'storage_limit_mb';

class HiveLogOptionsRepository implements LogOptionsRepository {
  HiveLogOptionsRepository(this._box, this._numbersBox);

  final Future<Box<bool>> _box;
  final Future<Box<int>> _numbersBox;

  @override
  Future<LogOptions> load() async {
    final box = await _box;
    final numbers = await _numbersBox;
    final limit = numbers.get(_storageLimitMbKey);
    return LogOptions(
      redactSensitiveDetails:
          box.get(
            _redactSensitiveDetailsKey,
            defaultValue: LogOptions.defaults.redactSensitiveDetails,
          ) ??
          LogOptions.defaults.redactSensitiveDetails,
      storageLimitMb: switch (limit) {
        final int mb when kLogStorageLimitOptionsMb.contains(mb) => mb,
        _ => LogOptions.defaultStorageLimitMb,
      },
    );
  }

  @override
  Future<void> save(LogOptions options) async {
    final box = await _box;
    final numbers = await _numbersBox;
    await box.put(_redactSensitiveDetailsKey, options.redactSensitiveDetails);
    await numbers.put(_storageLimitMbKey, options.storageLimitMb);
  }
}

LogOptionsRepository createLogOptionsRepository() => HiveLogOptionsRepository(
  Hive.openBox<bool>('log_capture_settings'),
  Hive.openBox<int>('log_storage_settings'),
);
