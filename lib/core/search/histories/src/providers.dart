// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../selected_tags/selected_tag_controller.dart';
import '../../selected_tags/types.dart';
import 'data/providers.dart';
import 'types/search_history.dart';

final searchHistoryProvider =
    AsyncNotifierProvider<SearchHistoryNotifier, SearchHistoryState>(
      SearchHistoryNotifier.new,
    );

/// The stored form of the search in [controller]: raw text when any tag is
/// raw, otherwise a JSON list of tags.
({String query, QueryType type})? historyQueryOf(
  SelectedTagController controller,
) {
  if (controller.tags.any((e) => e.isRaw)) {
    final raw = controller.rawTagsString;
    return raw.trim().isEmpty ? null : (query: raw, type: QueryType.simple);
  }

  final queries = controller.tags.map((e) => e.originalTag).toList();
  if (queries.isEmpty) return null;

  return (query: jsonEncode(queries), type: QueryType.list);
}

class SearchHistoryNotifier extends AsyncNotifier<SearchHistoryState> {
  @override
  Future<SearchHistoryState> build() async {
    final repo = await ref.watch(searchHistoryRepoProvider.future);
    final histories = await repo.getHistories();

    return SearchHistoryState.initial().copyWith(
      histories: histories,
      filteredHistories: histories,
    );
  }

  Future<void> clearHistories() async {
    final repo = await ref.read(searchHistoryRepoProvider.future);
    final success = await repo.clearAll();

    if (success) {
      state = AsyncData(SearchHistoryState.initial());
    }
  }

  Future<void> addHistoryFromController(
    SelectedTagController controller, {
    HistorySource source = HistorySource.search,
  }) async {
    if (historyQueryOf(controller) case (:final query, :final type)) {
      await addHistory(query, queryType: type, source: source);
    }
  }

  /// Saves the search in [controller], or unsaves it when it already is.
  Future<void> toggleSavedFromController(
    SelectedTagController controller,
  ) async {
    final key = historyQueryOf(controller);
    if (key == null) return;

    var current = await future;
    if (current.find(key.query, key.type) == null) {
      await addHistory(key.query, queryType: key.type);
      current = await future;
    }

    if (current.find(key.query, key.type) case final history?) {
      await setSaved(history, !history.saved);
    }
  }

  Future<void> addHistory(
    String history, {
    QueryType queryType = QueryType.simple,
    HistorySource source = HistorySource.search,
  }) async {
    // ignore empty history
    if (history.trim().isEmpty) return;

    // A search can start before the stored history has loaded; dropping the
    // entry then is what kept searches from being remembered.
    final currentState = await future;

    final config = ref.readConfigAuth;

    final repo = await ref.read(searchHistoryRepoProvider.future);

    final histories = await repo.addHistory(
      history,
      queryType: queryType,
      siteUrl: Uri.tryParse(config.url)?.host ?? '',
      booruTypeName: config.booruType.name,
      source: source,
    );

    state = AsyncData(
      currentState.copyWith(
        histories: histories,
      ),
    );

    filterHistories(currentState.currentQuery);
  }

  Future<void> removeHistory(SearchHistory history) async {
    final currentState = await future;

    final repo = await ref.read(searchHistoryRepoProvider.future);

    final histories = await repo.removeHistory(history);

    state = AsyncData(
      currentState.copyWith(
        histories: histories,
      ),
    );

    filterHistories(currentState.currentQuery);
  }

  Future<void> setSaved(SearchHistory history, bool saved) async {
    final currentState = await future;
    final repo = await ref.read(searchHistoryRepoProvider.future);
    final histories = await repo.setSaved(history, saved);

    state = AsyncData(currentState.copyWith(histories: histories));
    filterHistories(currentState.currentQuery);
  }

  Future<void> reorderSaved(List<SearchHistory> saved) async {
    final currentState = await future;
    final repo = await ref.read(searchHistoryRepoProvider.future);
    final histories = await repo.reorderSaved(saved);

    state = AsyncData(currentState.copyWith(histories: histories));
    filterHistories(currentState.currentQuery);
  }

  void filterHistories(String pattern) {
    final currentState = state.value;

    if (currentState == null) return;

    final filteredHistories = currentState.histories
        .where((e) => e.query.contains(pattern))
        .toList();
    state = AsyncData(
      currentState.copyWith(
        currentQuery: pattern,
        filteredHistories: filteredHistories,
      ),
    );
  }

  void resetFilter() {
    final query = state.value?.currentQuery ?? '';

    if (query.isEmpty) return;

    filterHistories('');
  }
}

class SearchHistoryState {
  SearchHistoryState({
    required this.histories,
    required this.filteredHistories,
    required this.currentQuery,
  });

  SearchHistoryState.initial()
    : histories = [],
      filteredHistories = [],
      currentQuery = '';

  final List<SearchHistory> histories;
  final List<SearchHistory> filteredHistories;
  final String currentQuery;

  /// Saved searches in the order the user keeps them.
  List<SearchHistory> get saved => [
    for (final h in histories)
      if (h.saved) h,
  ]..sort((a, b) => a.savedOrder.compareTo(b.savedOrder));

  SearchHistory? find(String query, QueryType type) => histories
      .where((h) => h.query == query && h.queryType == type)
      .firstOrNull;

  SearchHistoryState copyWith({
    List<SearchHistory>? histories,
    List<SearchHistory>? filteredHistories,
    String? currentQuery,
  }) {
    return SearchHistoryState(
      histories: histories ?? this.histories,
      filteredHistories: filteredHistories ?? this.filteredHistories,
      currentQuery: currentQuery ?? this.currentQuery,
    );
  }
}
