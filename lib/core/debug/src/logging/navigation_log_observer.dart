// Flutter imports:
import 'package:flutter/widgets.dart';

// Project imports:
import '../../../../foundation/loggers.dart';

/// Logs each screen and popup that opens or closes, by route path only, so
/// search terms in a query string stay out of the safe message.
class NavigationLogObserver extends NavigatorObserver {
  NavigationLogObserver(this.logger);

  final Logger logger;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _log('Opened', route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _log('Closed', route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) _log('Replaced with', newRoute);
  }

  void _log(String action, Route<dynamic> route) {
    final name = route.settings.name;
    logger.info(
      'Navigation',
      '$action ${routeLogName(name, route.runtimeType)}',
      sensitiveMessage: name == null ? null : '$action $name',
    );
  }
}

String routeLogName(String? name, Type routeType) => switch (name) {
  final n? when n.isNotEmpty => n.split('?').first,
  _ => switch ('$routeType') {
    final t when t.contains('Dialog') => 'dialog',
    final t when t.contains('BottomSheet') => 'bottom sheet',
    final t when t.contains('Popup') => 'menu',
    final t => t.split('<').first,
  },
};
