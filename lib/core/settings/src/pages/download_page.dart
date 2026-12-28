// Flutter imports:
import 'package:flutter/gestures.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../foundation/info/device_info.dart';
import '../../../../foundation/platform.dart';
import '../../../configs/config/providers.dart';
import '../../../configs/config/widgets.dart';
import '../../../configs/create/routes.dart';
import '../../../configs/manage/providers.dart';
import '../../../downloads/background/battery_exemption.dart';
import '../../../downloads/configs/widgets.dart';
import '../../../downloads/downloader/providers.dart';
import '../../../downloads/downloader/types.dart';
import '../../../downloads/history/src/folder_scan.dart';
import '../../../downloads/sidecar/widgets.dart';
import '../../widgets.dart';
import '../providers/settings_notifier.dart';
import '../providers/settings_provider.dart';
import '../types/settings.dart';
import '../widgets/settings_page_scaffold.dart';

class DownloadPage extends ConsumerStatefulWidget {
  const DownloadPage({
    super.key,
  });

  @override
  ConsumerState<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends ConsumerState<DownloadPage> {
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final notifer = ref.watch(settingsNotifierProvider.notifier);
    final strings = context.t.settings.download;
    final wifiDownloadConstraintSupported = ref.watch(
      wifiDownloadConstraintSupportedProvider,
    );

    return SettingsPageScaffold(
      title: Text(context.t.settings.download.title),
      children: [
        DownloadSettingsInteractionBlocker(
          child: DownloadFolderSelectorSection(
            storagePath: settings.downloadPath,
            onPathChanged: (path) =>
                notifer.updateSettings(settings.copyWith(downloadPath: path)),
            deviceInfo: ref.watch(deviceInfoProvider),
          ),
        ),
        const SizedBox(height: 12),
        KurumiSettingsTile(
          title: Text(context.t.settings.download.quality),
          selectedOption: settings.downloadQuality,
          items: DownloadQuality.values,
          onChanged: (value) =>
              notifer.updateSettings(settings.copyWith(downloadQuality: value)),
          optionBuilder: (value) => switch (value) {
            DownloadQuality.original => Text(
              context.t.settings.download.qualities.original,
            ),
            DownloadQuality.sample => Text(
              context.t.settings.download.qualities.sample,
            ),
            DownloadQuality.preview => Text(
              context.t.settings.download.qualities.preview,
            ),
          },
        ),
        const SizedBox(height: 4),
        if (ref.watch(appPlatformProvider).isMobile) ...[
          KurumiSettingsTile(
            title: Text(context.t.settings.download.network.title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t.settings.download.network.description),
                if (!wifiDownloadConstraintSupported)
                  Text(
                    context.t.generic.requirement.android.version_or_later(
                      version: AndroidVersions.android9.release,
                    ),
                  ),
              ],
            ),
            selectedOption: settings.downloadNetworkPolicy,
            items: DownloadNetworkPolicy.values,
            onChanged: (value) => notifer.updateSettings(
              settings.copyWith(downloadNetworkPolicy: value),
            ),
            isOptionEnabled: (value) =>
                value != DownloadNetworkPolicy.wifiOnly ||
                wifiDownloadConstraintSupported,
            optionBuilder: (value) {
              final label = switch (value) {
                DownloadNetworkPolicy.anyNetwork =>
                  context.t.settings.download.network.any_network,
                DownloadNetworkPolicy.wifiOnly =>
                  context.t.settings.download.network.wifi_only,
                DownloadNetworkPolicy.askOnMobileData =>
                  context.t.settings.download.network.ask_on_mobile_data,
              };

              if (value != DownloadNetworkPolicy.wifiOnly ||
                  wifiDownloadConstraintSupported) {
                return Text(label);
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label),
                  Text(
                    context.t.generic.requirement.android.version_or_later(
                      version: AndroidVersions.android9.release,
                    ),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 4),
        ],
        KurumiSettingsTile<int>(
          title: Text(context.t.settings.download.max_concurrent),
          subtitle: Text(
            context.t.settings.download.max_concurrent_description,
          ),
          selectedOption: settings.maxConcurrentDownloads,
          items: [
            for (var n = 1; n <= kMaxConcurrentDownloadsLimit; n++) n,
          ],
          onChanged: (value) => notifer.updateSettings(
            settings.copyWith(maxConcurrentDownloads: value),
          ),
          optionBuilder: (value) => Text('$value'),
        ),
        KurumiSettingsTile<int>(
          title: Text(strings.max_per_site),
          subtitle: Text(strings.max_per_site_description),
          selectedOption: settings.maxDownloadsPerSite,
          items: [
            0,
            for (var n = 1; n < settings.maxConcurrentDownloads; n++) n,
          ],
          onChanged: (value) => notifer.updateSettings(
            settings.copyWith(maxDownloadsPerSite: value),
          ),
          optionBuilder: (value) =>
              Text(value == 0 ? strings.same_as_total : '$value'),
        ),
        KurumiSettingsTile<int>(
          title: Text(strings.lookup_workers),
          subtitle: Text(strings.lookup_workers_description),
          selectedOption: settings.bulkLookupWorkers,
          items: [for (var n = 1; n <= kMaxBulkLookupWorkers; n++) n],
          onChanged: (value) => notifer.updateSettings(
            settings.copyWith(bulkLookupWorkers: value),
          ),
          optionBuilder: (value) => Text('$value'),
        ),
        KurumiSettingsTile<int>(
          title: Text(strings.lookup_delay),
          subtitle: Text(strings.lookup_delay_description),
          selectedOption: settings.bulkLookupDelayMs,
          items: kBulkLookupDelayOptionsMs,
          onChanged: (value) => notifer.updateSettings(
            settings.copyWith(bulkLookupDelayMs: value),
          ),
          optionBuilder: (value) => Text(
            value == 0 ? strings.off : strings.seconds(n: value / 1000),
          ),
        ),
        if (isAndroid()) const _BackgroundSection(),
        const SizedBox(height: 4),
        KurumiSwitchListTile(
          title: Text(strings.confirm_folder),
          subtitle: Text(strings.confirm_folder_description),
          value: settings.confirmBulkDownloadFolder,
          onChanged: (value) => notifer.updateSettings(
            settings.copyWith(confirmBulkDownloadFolder: value),
          ),
        ),
        const SizedBox(height: 4),
        KurumiSwitchListTile(
          title: Text(context.t.bulk_downloads.options.enable_notification),
          value: settings.downloadNotificationsEnabled,
          onChanged: (value) async {
            await notifer.updateSettings(
              settings.copyWith(downloadNotificationsEnabled: value),
            );
          },
        ),
        const SizedBox(height: 4),
        KurumiSwitchListTile(
          title: Text(context.t.settings.download.skip_existing_files),
          subtitle: Text(
            context.t.settings.download.skip_existing_files_explanation,
          ),
          value: settings.downloadFileExistedBehavior.skipDownloadIfExists,
          onChanged: (value) async {
            await notifer.updateSettings(
              settings.copyWith(
                downloadFileExistedBehavior: value
                    ? DownloadFileExistedBehavior.skip
                    : DownloadFileExistedBehavior.appDecide,
              ),
            );
          },
        ),
        KurumiSettingsHeader(
          label: context.t.settings.download.folders.title,
        ),
        KurumiSwitchListTile(
          title: Text(context.t.settings.download.folders.by_site),
          subtitle: Text(context.t.settings.download.folders.by_site_example),
          value: settings.downloadFolderBySite,
          onChanged: (value) => notifer.updateSettings(
            settings.copyWith(downloadFolderBySite: value),
          ),
        ),
        KurumiSwitchListTile(
          title: Text(context.t.settings.download.folders.by_search),
          subtitle: Text(
            context.t.settings.download.folders.by_search_example,
          ),
          value: settings.downloadFolderBySearch,
          onChanged: (value) => notifer.updateSettings(
            settings.copyWith(downloadFolderBySearch: value),
          ),
        ),
        KurumiSwitchListTile(
          title: Text(context.t.settings.download.folders.by_media_type),
          subtitle: Text(
            context.t.settings.download.folders.by_media_type_example,
          ),
          value: settings.downloadFolderByMediaType,
          onChanged: (value) => notifer.updateSettings(
            settings.copyWith(downloadFolderByMediaType: value),
          ),
        ),
        SidecarFormatTile(
          value: settings.downloadSidecarFormat,
          onChanged: (value) => notifer.updateSettings(
            settings.copyWith(downloadSidecarFormat: value),
          ),
        ),
        const BooruConfigMoreSettingsRedirectCard.download(),
      ],
    );
  }
}

class _BackgroundSection extends ConsumerWidget {
  const _BackgroundSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.t.settings.download.background;
    final exempt = switch (ref.watch(batteryExemptionProvider)) {
      AsyncData(:final value) => value,
      _ => false,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KurumiSettingsHeader(label: strings.title),
        ListTile(
          leading: Icon(
            exempt ? Icons.battery_full : Icons.battery_alert,
            color: exempt ? null : Theme.of(context).colorScheme.error,
          ),
          title: Text(strings.battery),
          subtitle: Text(exempt ? strings.battery_on : strings.battery_off),
          trailing: exempt
              ? null
              : FilledButton(
                  onPressed: () =>
                      ref.read(batteryExemptionProvider.notifier).request(),
                  child: Text(strings.allow),
                ),
        ),
        ListTile(
          leading: const Icon(Icons.folder_open),
          title: Text(strings.rescan),
          subtitle: Text(strings.rescan_description),
          trailing: FilledButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final added = await ref
                  .read(downloadedFolderScanProvider.notifier)
                  .scan();
              messenger.showSnackBar(
                SnackBar(content: Text(strings.rescan_done(n: added))),
              );
            },
            child: Text(strings.rescan_action),
          ),
        ),
      ],
    );
  }
}

class DownloadSettingsInteractionBlocker extends ConsumerWidget {
  const DownloadSettingsInteractionBlocker({
    required this.child,
    super.key,
    this.padding,
    this.onNavigateAway,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final void Function()? onNavigateAway;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasCustomDownload = ref.watch(
      currentReadOnlyBooruConfigDownloadProvider.select(
        (value) => switch (value.location) {
          final location? when location.isNotEmpty => true,
          _ => false,
        },
      ),
    );
    final config = ref.watchConfig;
    final theme = Kurumi.themeOf(context);

    return SettingsInteractionBlocker(
      padding: padding,
      block: hasCustomDownload,
      description: RichText(
        text: TextSpan(
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.hintColor,
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
          children: [
            const TextSpan(
              text: 'This setting is overridden. Go to ',
            ),
            TextSpan(
              text: 'Download',
              recognizer: TapGestureRecognizer()
                ..onTap = () {
                  goToUpdateBooruConfigPage(
                    ref,
                    config: config,
                    initialTab: 'download',
                  );

                  onNavigateAway?.call();
                },
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const TextSpan(
              text: ' page instead.',
            ),
          ],
        ),
      ),
      child: child,
    );
  }
}
