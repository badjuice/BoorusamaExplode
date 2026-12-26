// Package imports:
import 'package:coreutils/coreutils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../foundation/info/package_info.dart';
import '../../config_widgets/website_logo.dart';
import '../../configs/config/types.dart';
import '../../configs/manage/providers.dart';
import '../../settings/providers.dart';
import '../../widgets/reboot.dart';
import '../preparation/preparation_pipeline.dart';
import '../types/types.dart';
import '../utils/json_handler.dart';
import '../widgets/backup_restore_tile.dart';
import '../widgets/import_booru_configs_alert_dialog.dart';
import 'json_source.dart';
import 'profile_import_merge.dart';

export 'profile_import_merge.dart' show ProfileImportMode;

class BooruConfigExportData {
  BooruConfigExportData({
    required this.data,
    required this.exportData,
  });

  int get version => exportData.version;
  DateTime? get exportDate => exportData.exportDate;
  Version? get exportVersion => exportData.exportVersion;
  final List<BooruConfig> data;
  final ExportDataPayload exportData;
}

Future<ProfileImportMode?> showImportBooruConfigsAlertDialog(
  BuildContext context, {
  required BooruConfigExportData data,
}) {
  return showDialog<ProfileImportMode>(
    context: context,
    routeSettings: const RouteSettings(name: 'booru_import_overwrite_alert'),
    builder: (context) => ImportBooruConfigsAlertDialog(data: data),
  );
}

const kBooruConfigsExporterImporterVersion = 1;

class BooruConfigsBackupSource extends JsonBackupSource<List<BooruConfig>> {
  factory BooruConfigsBackupSource(Ref ref) =>
      BooruConfigsBackupSource._(ref, _ImportChoice());

  BooruConfigsBackupSource._(Ref ref, _ImportChoice choice)
    : super(
        id: 'profiles',
        priority: 99999, // Lowest priority - show last
        version: kBooruConfigsExporterImporterVersion,
        appVersion: ref.read(appVersionProvider),
        dataGetter: () async => ref.read(booruConfigProvider),
        executor: (configs, uiContext) async {
          final mode = choice.take();
          final configRepo = ref.read(booruConfigRepoProvider);
          final settings = ref.read(settingsProvider);

          final List<BooruConfig> all;
          final BooruConfig? current;
          if (mode == ProfileImportMode.add) {
            final existing = ref.read(booruConfigProvider);
            await configRepo.addAll(profilesToAdd(existing, configs));
            all = await configRepo.getAll();
            current =
                all
                    .where((c) => c.id == settings.currentBooruConfigId)
                    .firstOrNull ??
                all.firstOrNull;
          } else {
            await configRepo.clear();
            all = await configRepo.addAll(configs);
            current = all.firstOrNull;
          }

          if (uiContext != null && uiContext.mounted && current != null) {
            Reboot.start(
              uiContext,
              RebootData(config: current, configs: all, settings: settings),
            );
          }
        },
        handler: ListHandler<BooruConfig>(
          parser: BooruConfig.fromJson,
          encoder: (config) => config.toJson(),
        ),
        extraSteps: [
          _BooruConfigValidationStep(),
          _BooruConfigConfirmationStep(ref, choice),
        ],
        ref: ref,
      );

  @override
  String get displayName => 'Booru profiles';

  @override
  Widget buildTile(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final configs = ref.watch(booruConfigProvider);
        final first5Configs = configs.take(5).toList();

        return DefaultBackupTile(
          source: this,
          title: 'Booru profiles',
          icon: Symbols.settings,
          subtitle: '${configs.length} profiles',
          extra: first5Configs.isNotEmpty
              ? [
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...first5Configs.map(
                        (e) => ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ConfigAwareWebsiteLogo.fromConfig(e.auth),
                        ),
                      ),
                      if (first5Configs.length < configs.length)
                        Text(
                          '+${configs.length - first5Configs.length}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Kurumi.themeOf(
                              context,
                            ).colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ]
              : null,
        );
      },
    );
  }
}

// Custom validation step for booru configs
class _BooruConfigValidationStep extends PreparationStep<List<BooruConfig>> {
  @override
  Future<PreparationContext<List<BooruConfig>>> execute(
    PreparationContext<List<BooruConfig>> context,
    BuildContext? uiContext,
  ) async {
    final configs = context.parsedData;

    // Validate that we have at least one config
    if (configs.isEmpty) {
      throw Exception('No booru profiles found in backup data');
    }

    // Validate config structure
    for (final config in configs) {
      if (config.name.isEmpty || config.url.isEmpty) {
        throw Exception('Invalid booru profile data: missing name or URL');
      }
    }

    return context;
  }
}

// Custom confirmation step for booru configs
class _ImportChoice {
  var _mode = ProfileImportMode.replace;

  void choose(ProfileImportMode mode) => _mode = mode;

  /// The chosen mode, reset to replace for the next import.
  ProfileImportMode take() {
    final mode = _mode;
    _mode = ProfileImportMode.replace;
    return mode;
  }
}

class _BooruConfigConfirmationStep extends PreparationStep<List<BooruConfig>> {
  const _BooruConfigConfirmationStep(this.ref, this.choice);

  final Ref ref;
  final _ImportChoice choice;

  @override
  Future<PreparationContext<List<BooruConfig>>> execute(
    PreparationContext<List<BooruConfig>> context,
    BuildContext? uiContext,
  ) async {
    // Skip confirmation if no UI context (headless operation)
    if (uiContext == null || !uiContext.mounted) return context;

    final existingConfigs = ref.read(booruConfigProvider);

    // Skip confirmation if no existing configs
    if (existingConfigs.isEmpty) return context;

    final exportData = BooruConfigExportData(
      data: context.parsedData,
      exportData: context.metadata,
    );

    final mode = await showImportBooruConfigsAlertDialog(
      uiContext,
      data: exportData,
    );
    if (mode == null) throw const ImportCancelledException();
    choice.choose(mode);

    return context;
  }
}
