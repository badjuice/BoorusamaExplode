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
    final theme = Kurumi.themeOf(context);

    void select(ImageListType type) {
      ref
          .read(settingsNotifierProvider.notifier)
          .updateWith(
            (s) => s.copyWith(listing: s.listing.copyWith(imageListType: type)),
          );
      Navigator.of(context).pop();
    }

    Widget section(String title, Iterable<ImageListType> types) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        for (final type in types)
          ListTile(
            leading: Icon(
              type.icon,
              fill: type == current ? 1 : 0,
              color: type == current ? theme.colorScheme.primary : null,
            ),
            title: Text(type.localize(context)),
            trailing: type == current
                ? Icon(Symbols.check, color: theme.colorScheme.primary)
                : null,
            selected: type == current,
            onTap: () => select(type),
          ),
      ],
    );

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          section(
            context.t.settings.image_list.cards,
            ImageListType.values.where((t) => !t.isList),
          ),
          section(
            context.t.settings.image_list.lists,
            ImageListType.values.where((t) => t.isList),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
