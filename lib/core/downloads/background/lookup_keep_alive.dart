// Flutter imports:
import 'package:flutter/services.dart';

// Project imports:
import '../../../foundation/platform.dart';

const _channel = MethodChannel('lookup_keep_alive');
const _minUpdateGap = Duration(seconds: 2);

/// Holds a foreground service, with a notification, while bulk downloads
/// wait for file links, so Android keeps the app running if it's left.
class LookupKeepAlive {
  var _running = false;
  var _shownCount = -1;
  String? _shownTitle;
  DateTime? _shownAt;

  /// [title] and [unit] replace "Getting file links" and "posts waiting",
  /// for other work that keeps the app running.
  Future<void> update(int waiting, {String? title, String? unit}) async {
    if (!isAndroid()) return;
    try {
      if (waiting == 0) {
        if (!_running) return;
        _running = false;
        _shownCount = -1;
        await _channel.invokeMethod<bool>('stop');
        return;
      }
      final now = DateTime.now();
      final recent = switch (_shownAt) {
        final at? => now.difference(at) < _minUpdateGap,
        null => false,
      };
      final sameTitle = title == _shownTitle;
      if (_running && sameTitle && (waiting == _shownCount || recent)) return;
      _shownAt = now;
      _shownCount = waiting;
      _shownTitle = title;
      _running =
          await _channel.invokeMethod<bool>('start', {
            'count': waiting,
            'title': ?title,
            'unit': ?unit,
          }) ??
          false;
    } on PlatformException catch (_) {
      _running = false;
    } on MissingPluginException catch (_) {
      _running = false;
    }
  }
}
