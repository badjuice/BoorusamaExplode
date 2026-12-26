// Flutter imports:
import 'package:flutter/foundation.dart';

// Project imports:
import '../../../../foundation/loggers.dart';

const _kStackLines = 8;

/// Writes uncaught framework and async errors to [logger], then hands them to
/// the handlers that were installed before.
void logUncaughtErrors(Logger logger) {
  final previousFlutter = FlutterError.onError;
  FlutterError.onError = (details) {
    final (level, message) = describeFlutterError(details);
    logger.log(
      'Error',
      message,
      level: level,
      sensitiveMessage: '$message\n${details.exceptionAsString()}',
    );
    (previousFlutter ?? FlutterError.presentError)(details);
  };

  final previousAsync = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    final message = describeUncaughtError(error, stack);
    logger.error('Error', message, sensitiveMessage: '$message\n$error');
    return previousAsync?.call(error, stack) ?? false;
  };
}

(LogLevel, String) describeFlutterError(FlutterErrorDetails details) {
  final type = details.exception.runtimeType;
  final where = switch (details.library) {
    final l? when l.isNotEmpty => ' in $l',
    _ => '',
  };
  // A broken or missing picture is a network event, not a crash.
  final level = details.library == 'image resource service'
      ? LogLevel.warning
      : LogLevel.error;
  return (level, 'Uncaught $type$where${_stackText(details.stack)}');
}

String describeUncaughtError(Object error, StackTrace stack) =>
    'Uncaught async ${error.runtimeType}${_stackText(stack)}';

String _stackText(StackTrace? stack) {
  final lines = (stack?.toString() ?? '')
      .split('\n')
      .where((l) => l.trim().isNotEmpty)
      .take(_kStackLines)
      .toList();
  return lines.isEmpty ? '' : '\n${lines.join('\n')}';
}
