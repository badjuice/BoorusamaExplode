// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../router.dart';
import '../pages/stats_page.dart';

GoRoute statsRoute() => GoRoute(
  path: 'stats',
  name: '/stats',
  pageBuilder: genericMobilePageBuilder(
    builder: (context, state) => const StatsPage(),
  ),
);

void goToStatsPage(WidgetRef ref) {
  ref.router.push(Uri(path: '/stats').toString());
}
