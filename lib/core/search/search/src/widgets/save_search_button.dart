// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../histories/providers.dart';
import '../../../selected_tags/selected_tag_controller.dart';

/// Button next to the search's menu that keeps the current tag combination in the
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
          visualDensity: VisualDensity.compact,
          tooltip: saved ? strings.unsave : strings.save,
          icon: SavedSearchIcon(saved: saved),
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

/// A magnifier with a small heart on its corner, filled red when the search
/// is saved. The magnifier is mirrored, handle to the bottom left, so the
/// heart sits in the free corner instead of over the glass.
class SavedSearchIcon extends StatelessWidget {
  const SavedSearchIcon({
    required this.saved,
    super.key,
  });

  final bool saved;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final size = iconTheme.size ?? 24;
    final background = Theme.of(context).colorScheme.surface;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.flip(
            flipX: true,
            child: Icon(Symbols.search, size: size),
          ),
          Positioned(
            right: -size * 0.12,
            bottom: -size * 0.1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: background,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(1.5),
                child: Icon(
                  Symbols.favorite,
                  size: size * 0.55,
                  fill: saved ? 1 : 0,
                  weight: 600,
                  color: saved ? Colors.red : iconTheme.color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
