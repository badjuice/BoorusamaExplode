// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../router.dart';
import '../pages/download_page.dart';

void goToSettingsPage(
  WidgetRef ref, {
  String? scrollTo,
}) {
  ref.router.push(
    Uri(
      path: '/settings',
      queryParameters: {
        'scrollTo': ?scrollTo,
      },
    ).toString(),
  );
}

Future<void> openImageViewerSettingsPage(WidgetRef ref) {
  return ref.router.push(
    Uri(
      path: '/settings',
      queryParameters: {
        'initial': 'viewer',
      },
    ).toString(),
  );
}

/// Opens the download settings on their own, so back returns to the caller
/// instead of the settings menu.
Future<void> openDownloadSettingsPage(BuildContext context) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DownloadPage()),
    );

Future<void> openAppearancePage(WidgetRef ref) {
  return ref.router.push(
    Uri(
      path: '/settings',
      queryParameters: {
        'initial': 'appearance',
      },
    ).toString(),
  );
}

Future<void> openDataAndStoragePage(WidgetRef ref) {
  return ref.router.push(
    Uri(
      path: '/settings',
      queryParameters: {
        'initial': 'data_and_storage',
      },
    ).toString(),
  );
}
