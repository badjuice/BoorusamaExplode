// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

// Project imports:
import '../../../foundation/platform.dart';

/// Whether Android lets the app run in the background without battery
/// limits. Phones that stop apps hard, like Xiaomi's, otherwise kill long
/// downloads and imports.
final batteryExemptionProvider =
    AsyncNotifierProvider<BatteryExemptionNotifier, bool>(
      BatteryExemptionNotifier.new,
    );

class BatteryExemptionNotifier extends AsyncNotifier<bool> {
  var _askedThisSession = false;

  @override
  Future<bool> build() async => switch (isAndroid()) {
    true => Permission.ignoreBatteryOptimizations.isGranted,
    false => true,
  };

  /// Shows Android's dialog that exempts the app.
  Future<bool> request() async {
    if (!isAndroid()) return true;
    final granted =
        (await Permission.ignoreBatteryOptimizations.request()).isGranted;
    state = AsyncData(granted);
    return granted;
  }

  /// Asks once per session, before a download that can run for a long time.
  Future<void> askBeforeLongDownload() async {
    if (_askedThisSession || await future) return;
    _askedThisSession = true;
    await request();
  }
}
