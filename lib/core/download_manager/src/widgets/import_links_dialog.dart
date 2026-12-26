// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../foundation/filesystem.dart';
import '../../../../foundation/picker.dart';
import '../data/link_import.dart';

/// Asks for post links, pasted or read from a .txt file, and returns the
/// text, or null when dismissed.
class ImportLinksDialog extends ConsumerStatefulWidget {
  const ImportLinksDialog({super.key});

  @override
  ConsumerState<ImportLinksDialog> createState() => _ImportLinksDialogState();
}

class _ImportLinksDialogState extends ConsumerState<ImportLinksDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openFile() async {
    await pickSingleFilePathToastOnError(
      context: context,
      picker: ref.read(appFilePickerProvider),
      onPick: (path) async {
        final text = await ref.read(appFileSystemProvider).readString(path);
        if (!mounted) return;
        _controller.text = text;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.t.download;

    return AlertDialog(
      title: Text(strings.import_links),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.import_links_description),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              minLines: 4,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: strings.import_links_hint,
              ),
            ),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Text(
                strings.import_links_found(
                  n: parsePostLinks(_controller.text).length,
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Symbols.folder_open),
          label: Text(strings.import_links_open_file),
          onPressed: _openFile,
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t.generic.action.cancel),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => FilledButton.icon(
            icon: const Icon(Symbols.download),
            label: Text(strings.import_links_queue),
            onPressed: parsePostLinks(_controller.text).isEmpty
                ? null
                : () => Navigator.of(context).pop(_controller.text),
          ),
        ),
      ],
    );
  }
}
