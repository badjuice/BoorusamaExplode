// Package imports:
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../../foundation/platform.dart';
import '../../../../cache/providers.dart';
import '../../../../router.dart';
import '../../../../tags/favorites/types.dart';
import '../../../../tags/favorites/widgets.dart';
import '../../../../themes/colors/providers.dart';
import '../../../selected_tags/types.dart';
import 'constants.dart';

// Sorts worked out on the phone; post-count sorts would query the site for
// every tag each time search opens.
final _kLocalSorts = FavoriteTagsSortType.values
    .where((t) => !t.byPostCount)
    .toList();

class FavoriteTagsSection extends ConsumerWidget {
  const FavoriteTagsSection({
    required this.selectedLabel,
    required this.onTagTap,
    super.key,
  });

  final String selectedLabel;
  final ValueChanged<FavoriteTag>? onTagTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.watch(
      miscDataProvider(kSearchSelectedFavoriteTagLabelKey).notifier,
    );
    final sortData = miscDataProvider(kSearchFavoriteTagSortKey);
    final sortName = ref.watch(sortData);
    final sortType =
        _kLocalSorts.firstWhereOrNull((t) => t.name == sortName) ??
        FavoriteTagsSortType.nameAZ;

    return Padding(
      padding: const EdgeInsets.only(
        left: 8,
        right: 8,
        bottom: 8,
      ),
      child: FavoriteTagsFilterScope(
        initialValue: selectedLabel,
        sortType: sortType,
        builder: (_, tags, labels, selected) => OptionTagsArenaNoEdit(
          title: context.t.favorite_tags.favorites,
          titleTrailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: FavoriteTagLabelSelectorField(
                  selected: selected,
                  labels: labels,
                  onSelect: (value) => notifier.put(value),
                ),
              ),
              PopupMenuButton<FavoriteTagsSortType>(
                tooltip: favoriteTagsSortLabel(sortType, context),
                icon: const Icon(Symbols.sort, size: 20),
                onSelected: (value) =>
                    ref.read(sortData.notifier).put(value.name),
                itemBuilder: (context) => [
                  for (final type in _kLocalSorts)
                    CheckedPopupMenuItem(
                      value: type,
                      checked: type == sortType,
                      child: Text(favoriteTagsSortLabel(type, context)),
                    ),
                ],
              ),
            ],
          ),
          children: _buildFavoriteTags(ref, tags),
        ),
      ),
    );
  }

  List<Widget> _buildFavoriteTags(
    WidgetRef ref,
    List<FavoriteTag> tags,
  ) {
    return [
      ...tags.mapIndexed((index, tag) {
        final colors = ref
            .watch(booruChipColorsProvider)
            .fromColor(
              Kurumi.themeOf(ref.context).colorScheme.onSurface,
            );

        return KurumiMaterialRawChip(
          visualDensity: VisualDensity.compact,
          onPressed: () => onTagTap?.call(tag),
          avatar: tag.queryType == QueryType.simple
              ? Icon(
                  Symbols.code,
                  size: 16,
                  color: colors?.foregroundColor,
                )
              : null,
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  tag.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors?.foregroundColor,
                  ),
                ),
              ),
              FavoriteTagCount(
                tag: tag,
                fontSize: 11,
                color: colors?.foregroundColor.withValues(alpha: 0.7),
              ),
            ],
          ),
          backgroundColor: colors?.backgroundColor,
          side: colors != null
              ? BorderSide(
                  color: colors.borderColor,
                )
              : null,
          deleteIcon: Icon(
            Symbols.close,
            size: 18,
            color: colors?.foregroundColor,
          ),
        );
      }),
      if (tags.isEmpty) ...[
        const ImportTagButton(),
      ],
    ];
  }
}

class OptionTagsArenaNoEdit extends ConsumerWidget {
  const OptionTagsArenaNoEdit({
    required this.title,
    required this.children,
    super.key,
    this.titleTrailing,
  });

  final String title;
  final Widget? titleTrailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  title.toUpperCase(),
                  style: Kurumi.themeOf(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(32, 32),
                    shape: const CircleBorder(),
                    backgroundColor: Kurumi.themeOf(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                  ),
                  onPressed: () => ref.router.push('/favorite_tags'),
                  child: Icon(
                    Symbols.settings,
                    size: 16,
                    color: Kurumi.themeOf(context).colorScheme.onSurfaceVariant,
                    fill: 1,
                  ),
                ),
              ],
            ),
            Flexible(
              child: titleTrailing ?? const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Wrap(
          spacing: 4,
          runSpacing: ref.watch(appPlatformProvider).isDesktop ? 4 : 0,
          children: children,
        ),
      ],
    );
  }
}

class ImportTagButton extends StatelessWidget {
  const ImportTagButton({super.key});

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(shape: const StadiumBorder()),
      onPressed: () => goToFavoriteTagImportPage(context),
      child: Text(context.t.settings.backup_and_restore.import),
    );
  }
}
