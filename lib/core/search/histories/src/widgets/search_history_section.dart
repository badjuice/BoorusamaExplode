// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../../../core/widgets/widgets.dart';
import '../../../../../foundation/display/media_query_utils.dart';
import '../../../../../foundation/platform.dart';
import '../../../selected_tags/types.dart';
import '../types/search_history.dart';

class SearchHistorySection extends ConsumerWidget {
  const SearchHistorySection({
    required this.onHistoryTap,
    required this.histories,
    super.key,
    this.onFullHistoryRequested,
    this.onReorderRequested,
    this.maxHistory = 5,
    this.showTime = false,
    this.reverseScheme,
    this.title,
    this.onSavedToggle,
    this.onRemove,
  });

  final String? title;
  final ValueChanged<SearchHistory>? onSavedToggle;
  final ValueChanged<SearchHistory>? onRemove;
  final ValueChanged<SearchHistory> onHistoryTap;
  final void Function()? onFullHistoryRequested;
  final VoidCallback? onReorderRequested;
  final List<SearchHistory> histories;
  final int maxHistory;
  final bool showTime;
  final bool? reverseScheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return histories.isNotEmpty
        ? RemoveLeftPaddingOnLargeScreen(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        (title ?? context.t.search.history.history)
                            .toUpperCase(),
                        style: Kurumi.themeOf(context).textTheme.titleSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (onReorderRequested case final reorder?)
                        IconButton(
                          tooltip: context.t.search.history.reorder_saved,
                          onPressed: reorder,
                          icon: const Icon(Symbols.reorder),
                        ),
                      if (onFullHistoryRequested != null)
                        IconButton(
                          onPressed: onFullHistoryRequested,
                          icon: const Icon(Symbols.manage_history),
                        ),
                    ],
                  ),
                ),
                ...histories
                    .take(maxHistory)
                    .map(
                      (item) => Material(
                        color: Colors.transparent,
                        child: ListTile(
                          visualDensity: VisualDensity.compact,
                          title: SearchHistoryQueryWidget(
                            history: item,
                            reverseScheme: reverseScheme,
                          ),
                          contentPadding: const EdgeInsets.only(left: 8),
                          onTap: () => onHistoryTap(item),
                          trailing: _actions(context, item),
                          minTileHeight:
                              ref.watch(appPlatformProvider).isDesktop
                              ? 0
                              : null,
                          subtitle: showTime
                              ? DateTooltip(
                                  date: item.createdAt,
                                  child: Text(
                                    item.createdAt.fuzzify(
                                      locale: Localizations.localeOf(context),
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
              ],
            ),
          )
        : const SizedBox.shrink();
  }
}

extension on SearchHistorySection {
  Widget? _actions(BuildContext context, SearchHistory item) {
    if (onSavedToggle == null && onRemove == null) return null;
    final strings = context.t.search.history;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onSavedToggle case final toggle?)
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: item.saved ? strings.unsave : strings.save,
            icon: Icon(
              Symbols.favorite,
              fill: item.saved ? 1 : 0,
              color: item.saved ? Colors.red : null,
            ),
            onPressed: () => toggle(item),
          ),
        if (onRemove case final remove?)
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: strings.remove,
            icon: const Icon(Symbols.close),
            onPressed: () => remove(item),
          ),
      ],
    );
  }
}

class SearchHistoryQueryWidget extends StatelessWidget {
  const SearchHistoryQueryWidget({
    required this.history,
    super.key,
    this.reverseScheme,
  });

  final SearchHistory history;
  final bool? reverseScheme;

  @override
  Widget build(BuildContext context) {
    return switch (history.queryType) {
      QueryType.list => Wrap(
        spacing: 4,
        runSpacing: 4,
        children: history
            .queryAsList()
            .map(
              (e) => IgnorePointer(
                child: KurumiCompactChip(
                  label: e,
                  borderRadius: BorderRadius.circular(8),
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 8,
                  ),
                  backgroundColor: (reverseScheme ?? false)
                      ? Kurumi.themeOf(context).colorScheme.surface
                      : Kurumi.themeOf(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                ),
              ),
            )
            .toList(),
      ),
      _ => Text(history.query),
    };
  }
}
