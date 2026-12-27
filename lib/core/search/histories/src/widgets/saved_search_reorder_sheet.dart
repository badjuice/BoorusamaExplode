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

/// The only place the order of saved searches changes: drag the handles.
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
    final target = to > from ? to - 1 : to;
    final moved = items.removeAt(from);
    items.insert(target, moved);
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
        Flexible(
          child: ReorderableListView.builder(
            shrinkWrap: true,
            buildDefaultDragHandles: false,
            itemCount: items?.length ?? 0,
            onReorder: _move,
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
