// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:selection_mode/selection_mode.dart';

// Project imports:
import '../../../../settings/providers.dart';
import '../types/image_list_type.dart';

class PostListTypeButton extends ConsumerWidget {
  const PostListTypeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(
      imageListingSettingsProvider.select((v) => v.imageListType),
    );
    final selectionModeController = SelectionMode.maybeOf(context);

    Widget button() => IconButton(
      tooltip: context.t.settings.image_list.layout,
      style: IconButton.styleFrom(
        backgroundColor: context.extendedColorScheme.surfaceContainerOverlay,
        foregroundColor: context.extendedColorScheme.onSurfaceContainerOverlay,
      ),
      icon: Icon(current.icon, fill: 1),
      onPressed: () => Kurumi.showAppModalBottomSheet(
        context: context,
        routeSettings: const RouteSettings(name: 'post_list_type'),
        builder: (_) => const _PostListTypeSheet(),
      ),
    );

    return switch (selectionModeController) {
      final controller? => ListenableBuilder(
        listenable: controller,
        builder: (_, _) =>
            controller.isActive ? const SizedBox.shrink() : button(),
      ),
      null => button(),
    };
  }
}

class _PostListTypeSheet extends ConsumerWidget {
  const _PostListTypeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(
      imageListingSettingsProvider.select((v) => v.imageListType),
    );

    void select(ImageListType type) {
      ref
          .read(settingsNotifierProvider.notifier)
          .updateWith(
            (s) => s.copyWith(listing: s.listing.copyWith(imageListType: type)),
          );
      Navigator.of(context).pop();
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final type in ImageListType.values)
              _LayoutRow(
                type: type,
                selected: type == current,
                onTap: () => select(type),
              ),
            const Divider(height: 16),
            _ColumnsRow(enabled: !current.isList),
          ],
        ),
      ),
    );
  }
}

class _LayoutRow extends StatelessWidget {
  const _LayoutRow({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final ImageListType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final color = selected ? theme.colorScheme.primary : null;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 24,
              child: Icon(
                type.icon,
                size: 24,
                fill: selected ? 1 : 0,
                color: color,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                type.localize(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : null,
                ),
              ),
            ),
            SizedBox.square(
              dimension: 24,
              child: selected ? Icon(Symbols.check, color: color) : null,
            ),
          ],
        ),
      ),
    );
  }
}

const _kColumnChoices = [0, 2, 3, 4];

/// Auto, 2, 3 or 4 columns for grid layouts. Lists have one column, so the
/// row stays in place but greyed out while a list is picked.
class _ColumnsRow extends ConsumerWidget {
  const _ColumnsRow({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.t.settings.image_list;
    final current = ref.watch(
      imageListingSettingsProvider.select((v) => v.gridColumns),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          const SizedBox.square(
            dimension: 24,
            child: Icon(Symbols.view_column, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(strings.columns)),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (final n in _kColumnChoices)
                ButtonSegment(
                  value: n,
                  label: Text(n == 0 ? strings.columns_auto : '$n'),
                ),
            ],
            selected: {current},
            onSelectionChanged: enabled
                ? (value) => ref
                      .read(settingsNotifierProvider.notifier)
                      .updateWith(
                        (s) => s.copyWith(
                          listing: s.listing.copyWith(gridColumns: value.first),
                        ),
                      )
                : null,
          ),
        ],
      ),
    );
  }
}
