// Project imports:
import '../../../selected_tags/types.dart';
import 'search_history.dart';

const kSearchHistoryTable = 'search_history';

abstract class SearchHistoryRepository {
  Future<List<SearchHistory>> getHistories();
  Future<List<SearchHistory>> addHistory(
    String query, {
    required QueryType queryType,
    required String booruTypeName,
    required String siteUrl,
    HistorySource source = HistorySource.search,
  });
  Future<List<SearchHistory>> removeHistory(SearchHistory history);
  Future<List<SearchHistory>> setSaved(SearchHistory history, bool saved);

  /// Stores [saved] as the new order of the saved searches.
  Future<List<SearchHistory>> reorderSaved(List<SearchHistory> saved);
  Future<bool> clearAll();
}
