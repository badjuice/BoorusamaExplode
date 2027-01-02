// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../providers.dart';
import '../types/search_history.dart';
import 'search_history_section.dart';

/// The only place the order of saved searches changes: drag the handles, or
/// apply one of the sort chips, which then stays as the manual order.
void showSavedSearchReorderSheet(BuildContext context) {
  Kurumi.showModalBottomSheet(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (context) => const _SavedSearchReorderSheet(),
  );
}

class _SavedSearchReorderSheet extends ConsumerStatefulWidget {
  const _SavedSearchReorderSheet();

  @override
  ConsumerState<_SavedSearchReorderSheet> createState() =>
      _SavedSearchReorderSheetState();
}

class _SavedSearchReorderSheetState
    extends ConsumerState<_SavedSearchReorderSheet> {
  List<SearchHistory>? _items;

  void _move(int from, int to) {
    final items = [...?_items];
    final moved = items.removeAt(from);
    items.insert(to, moved);
    setState(() => _items = items);
    ref.read(searchHistoryProvider.notifier).reorderSaved(items);
  }

  void _sort(SavedSearchSort sort) {
    final items = sortSavedSearches([...?_items], sort);
    setState(() => _items = items);
    ref.read(searchHistoryProvider.notifier).reorderSaved(items);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.t.search.history;
    final items = _items ??= ref.watch(searchHistoryProvider).value?.saved;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          title: Text(strings.reorder_saved),
          subtitle: Text(strings.reorder_saved_hint),
          trailing: IconButton(
            icon: const Icon(Symbols.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final sort in SavedSearchSort.values)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ActionChip(
                    avatar: Icon(sort.icon, size: 18),
                    label: Text(sort.localize(context)),
                    onPressed: (items?.length ?? 0) > 1
                        ? () => _sort(sort)
                        : null,
                  ),
                ),
            ],
          ),
        ),
        Flexible(
          child: ReorderableListView.builder(
            shrinkWrap: true,
            buildDefaultDragHandles: false,
            itemCount: items?.length ?? 0,
            onReorderItem: _move,
            itemBuilder: (context, index) {
              final item = items![index];
              return ListTile(
                key: ValueKey('${item.queryType?.name}:${item.query}'),
                title: SearchHistoryQueryWidget(history: item),
                trailing: ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Symbols.drag_handle),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

enum SavedSearchSort {
  nameAZ,
  nameZA,
  mostSearched,
  recentlySearched,
  newestSaved,
  oldestSaved,
  shortest;

  IconData get icon => switch (this) {
    nameAZ => Symbols.arrow_downward,
    nameZA => Symbols.arrow_upward,
    mostSearched => Symbols.trending_up,
    recentlySearched => Symbols.history,
    newestSaved => Symbols.new_releases,
    oldestSaved => Symbols.hourglass_bottom,
    shortest => Symbols.short_text,
  };

  String localize(BuildContext context) => switch (this) {
    nameAZ => context.t.sort.name_asc,
    nameZA => context.t.sort.name_desc,
    mostSearched => context.t.search.history.sort_most_searched,
    recentlySearched => context.t.search.history.sort_recently_searched,
    newestSaved => context.t.sort.recently_added,
    oldestSaved => context.t.sort.oldest_added,
    shortest => context.t.sort.shortest_name,
  };
}

List<SearchHistory> sortSavedSearches(
  List<SearchHistory> items,
  SavedSearchSort sort,
) {
  int byName(SearchHistory a, SearchHistory b) =>
      a.query.toLowerCase().compareTo(b.query.toLowerCase());

  return items.toList()..sort(
    (a, b) => switch (switch (sort) {
      SavedSearchSort.nameAZ => byName(a, b),
      SavedSearchSort.nameZA => byName(b, a),
      SavedSearchSort.mostSearched => b.searchCount.compareTo(a.searchCount),
      SavedSearchSort.recentlySearched => b.updatedAt.compareTo(a.updatedAt),
      SavedSearchSort.newestSaved => b.createdAt.compareTo(a.createdAt),
      SavedSearchSort.oldestSaved => a.createdAt.compareTo(b.createdAt),
      SavedSearchSort.shortest => a.query.length.compareTo(b.query.length),
    }) {
      0 => byName(a, b),
      final c => c,
    },
  );
}
