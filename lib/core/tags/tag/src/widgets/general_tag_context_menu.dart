// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../../foundation/clipboard.dart';
import '../../../../blacklists/providers.dart';
import '../../../../configs/config/providers.dart';
import '../../../../search/search/routes.dart';
import '../../../favorites/providers.dart';
import '../providers/exact_tag_count_provider.dart';
import '../types/exact_tag_count.dart';

class GeneralTagContextMenu extends ConsumerWidget
    with TagContextMenuItemsMixin {
  const GeneralTagContextMenu({
    required this.tag,
    required this.child,
    super.key,
    this.itemBindings = const {},
  });

  final String tag;
  final Widget child;
  final Map<String, void Function()> itemBindings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final globalNotifier = ref.watch(globalBlacklistedTagsProvider.notifier);

    return KurumiContextMenu(
      menuItemsBuilder: (_) => [
        copyButton(context, tag),
        searchButton(ref, tag),
        favoriteButton(tag),
        KurumiContextMenuTile(
          icon: Symbols.block,
          title: context.t.tags.actions.add_to_blacklist_global,
          onTap: () {
            globalNotifier.addTagWithToast(context, tag);
          },
        ),
        if (hasUnreliableTagCounts(ref.watchConfigAuth.url))
          KurumiContextMenuTile(
            icon: Symbols.calculate,
            title: context.t.tags.actions.count_exactly,
            onTap: () => _countExactly(context, ref),
          ),
        for (final entry in itemBindings.entries)
          KurumiContextMenuTile(
            title: entry.key,
            onTap: entry.value,
          ),
      ],
      child: child,
    );
  }
}

extension on GeneralTagContextMenu {
  Future<void> _countExactly(BuildContext context, WidgetRef ref) async {
    final strings = context.t.tags.actions;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(strings.counting(tag: tag))));

    final count = await ref
        .read(exactTagCountsProvider.notifier)
        .fetch(ref.readConfigAuth, tag);

    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            count == null
                ? strings.count_failed(tag: tag)
                : strings.count_result(tag: tag, count: count.toString()),
          ),
        ),
      );
  }
}

mixin TagContextMenuItemsMixin {
  Widget favoriteButton(String tag, {bool isRaw = false}) =>
      _FavoriteTagTile(tag: tag, isRaw: isRaw);

  Widget copyButton(BuildContext context, String tag) => KurumiContextMenuTile(
    icon: Symbols.content_copy,
    title: context.t.tags.actions.copy_single,
    onTap: () {
      AppClipboard.copyAndToast(
        context,
        tag,
        message: context.t.generic.copied,
      );
    },
  );

  Widget searchButton(WidgetRef ref, String tag) => KurumiContextMenuTile(
    icon: Symbols.search,
    title: ref.context.t.tags.actions.search_single,
    onTap: () {
      goToSearchPage(ref, tag: tag);
    },
  );
}

/// Adds the tag to the favorite tags, or offers to remove it once it is one.
class _FavoriteTagTile extends ConsumerWidget {
  const _FavoriteTagTile({required this.tag, required this.isRaw});

  final String tag;
  final bool isRaw;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoriteTagsProvider.select((tags) => tags.any((t) => t.name == tag)),
    );
    final notifier = ref.read(favoriteTagsProvider.notifier);

    return isFavorite
        ? KurumiContextMenuTile(
            icon: Symbols.star,
            iconColor: Colors.amber,
            title: context.t.post.action.remove_from_favorites,
            onTap: () => notifier.remove(tag),
          )
        : KurumiContextMenuTile(
            icon: Symbols.star,
            title: context.t.post.detail.add_to_favorites,
            onTap: () => notifier.add(tag, isRaw: isRaw),
          );
  }
}
