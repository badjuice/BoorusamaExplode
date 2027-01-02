// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ExternalLaunchMode {
  externalApplication,
  platformDefault,
  inAppWebView,
  inAppBrowser,
}

/// Sends web links that would leave the app to an in-app browser tab when
/// [inApp] is set. Other links and explicit modes pass through unchanged.
final class PreferredUrlLauncher implements ExternalUrlLauncher {
  const PreferredUrlLauncher(this._base, {required this.inApp});

  final ExternalUrlLauncher _base;
  final bool inApp;

  @override
  Future<bool> launch(
    Uri url, {
    ExternalLaunchMode mode = ExternalLaunchMode.externalApplication,
  }) => _base.launch(
    url,
    mode: switch (mode) {
      ExternalLaunchMode.externalApplication
          when inApp && (url.scheme == 'http' || url.scheme == 'https') =>
        ExternalLaunchMode.inAppBrowser,
      _ => mode,
    },
  );
}

abstract interface class ExternalUrlLauncher {
  Future<bool> launch(
    Uri url, {
    ExternalLaunchMode mode = ExternalLaunchMode.externalApplication,
  });
}

final externalUrlLauncherProvider = Provider<ExternalUrlLauncher>(
  (_) => throw UnimplementedError(
    'externalUrlLauncherProvider must be overridden',
  ),
);

Future<bool> launchExternalUrl(
  Uri url, {
  void Function()? onError,
  ExternalLaunchMode mode = ExternalLaunchMode.externalApplication,
  required ExternalUrlLauncher launcher,
}) async {
  if (!await launcher.launch(
    url,
    mode: mode,
  )) {
    onError?.call();

    return false;
  }

  return true;
}

Future<bool> launchExternalUrlString(
  String url, {
  void Function()? onError,
  ExternalLaunchMode mode = ExternalLaunchMode.externalApplication,
  required ExternalUrlLauncher launcher,
}) => launchExternalUrl(
  Uri.parse(url),
  onError: onError,
  mode: mode,
  launcher: launcher,
);
