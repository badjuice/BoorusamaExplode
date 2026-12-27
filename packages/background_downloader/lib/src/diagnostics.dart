/// Counts how downloader updates travel from the native side to listeners,
/// so a stall can be traced to the step where the counts stop growing.
class DownloaderDiagnostics {
  DownloaderDiagnostics._();

  static var nativeReceived = 0;
  static var nativeHandled = 0;
  static var nativeFailed = 0;
  static var nativeTimedOut = 0;
  static var queuedJobs = 0;
  static String? lastNativeMethod;
  static String? lastNativeError;
  static DateTime? lastNativeAt;

  static var toStream = 0;
  static var toGroupCallback = 0;
  static var toAwaitedTask = 0;
  static var withoutListener = 0;
  static var withoutUpdatesRequested = 0;

  static bool handlerAttached = false;
  static bool listenerRegistered = false;

  static String describe() {
    final last = switch (lastNativeAt) {
      final t? => ' last=$lastNativeMethod at ${t.toIso8601String()}',
      null => '',
    };
    final error = switch (lastNativeError) {
      final e? => ' lastError=$e',
      null => '',
    };
    return 'handler=${handlerAttached ? 'on' : 'off'} '
        'listener=${listenerRegistered ? 'yes' : 'no'} '
        'native received=$nativeReceived handled=$nativeHandled '
        'failed=$nativeFailed timedOut=$nativeTimedOut queued=$queuedJobs'
        '$last$error; emitted stream=$toStream callback=$toGroupCallback '
        'awaited=$toAwaitedTask noListener=$withoutListener '
        'notRequested=$withoutUpdatesRequested';
  }
}
