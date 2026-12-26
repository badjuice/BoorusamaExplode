// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../sources/booru_configs_source.dart';

class ImportBooruConfigsAlertDialog extends StatelessWidget {
  const ImportBooruConfigsAlertDialog({
    required this.data,
    super.key,
  });

  final BooruConfigExportData data;

  @override
  Widget build(BuildContext context) {
    return KurumiDialogContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 20),
          Text(
            context.t.settings.backup_and_restore.import_profiles.title
                .replaceAll('{count}', '${data.data.length}'),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.t.settings.backup_and_restore.import_profiles.description,
            style: const TextStyle(
              fontWeight: FontWeight.w400,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(ProfileImportMode.add),
            icon: const Icon(Icons.playlist_add),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                context.t.settings.backup_and_restore.import_profiles.add,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Kurumi.themeOf(
                context,
              ).colorScheme.errorContainer,
              foregroundColor: Kurumi.themeOf(
                context,
              ).colorScheme.onErrorContainer,
              shadowColor: Colors.transparent,
              elevation: 0,
            ),
            onPressed: () =>
                Navigator.of(context).pop(ProfileImportMode.replace),
            icon: const Icon(Icons.delete_sweep),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                context.t.settings.backup_and_restore.import_profiles.replace,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                context.t.generic.action.cancel,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Kurumi.themeOf(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
