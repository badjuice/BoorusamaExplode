// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../histories/providers.dart';
import '../../../selected_tags/selected_tag_controller.dart';

/// Heart on the results row that keeps the current tag combination in the
/// saved searches on the search page.
class SaveSearchButton extends ConsumerWidget {
  const SaveSearchButton({
    required this.controller,
    super.key,
  });

  final SelectedTagController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, _, _) {
        final key = historyQueryOf(controller);
        if (key == null) return const SizedBox.shrink();

        final saved = ref.watch(
          searchHistoryProvider.select(
            (s) => s.valueOrNull?.find(key.query, key.type)?.saved ?? false,
          ),
        );
        final strings = context.t.search.history;

        return IconButton(
          tooltip: saved ? strings.unsave : strings.save,
          icon: Icon(
            Symbols.favorite,
            fill: saved ? 1 : 0,
            color: saved ? Colors.red : null,
          ),
          onPressed: () {
            ref
                .read(searchHistoryProvider.notifier)
                .toggleSavedFromController(controller);
            ScaffoldMessenger.maybeOf(context)
              ?..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(saved ? strings.unsaved : strings.saved_toast),
                  duration: const Duration(seconds: 2),
                ),
              );
          },
        );
      },
    );
  }
}
