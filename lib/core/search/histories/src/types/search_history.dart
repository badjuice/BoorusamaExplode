// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../../../selected_tags/types.dart';

/// How a query reached the history.
enum HistorySource {
  /// Typed or picked in a search bar.
  search,

  /// Opened from elsewhere, such as tapping a tag on a post.
  navigation,
}

class SearchHistory extends Equatable with QueryTypeMixin {
  const SearchHistory({
    required this.query,
    required this.createdAt,
    required this.updatedAt,
    required this.searchCount,
    required this.queryType,
    required this.booruTypeName,
    required this.siteUrl,
    this.searched = true,
    this.visited = false,
    this.saved = false,
    this.savedOrder = 0,
  });

  factory SearchHistory.now(
    String query,
    QueryType queryType, {
    required String booruTypeName,
    required String siteUrl,
    HistorySource source = HistorySource.search,
  }) => SearchHistory(
    searched: source == HistorySource.search,
    visited: source == HistorySource.navigation,
    query: query,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
    searchCount: 0,
    queryType: queryType,
    booruTypeName: booruTypeName,
    siteUrl: siteUrl,
  );

  factory SearchHistory.fromMap(Map<Object?, Object?> map) => SearchHistory(
    query: switch (map['query']) {
      final String value => value,
      _ => '',
    },
    createdAt: switch (map['created_at']) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => DateTime.now(),
    },
    updatedAt: switch (map['updated_at']) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => DateTime.now(),
    },
    searchCount: switch (map['search_count']) {
      final int count => count,
      _ => 0,
    },
    queryType: parseQueryType(
      switch (map['type']) {
        final String value => value,
        _ => null,
      },
    ),
    booruTypeName: switch (map['booru_type_name']) {
      final String value => value,
      _ => '',
    },
    siteUrl: switch (map['site_url']) {
      final String value => value,
      _ => '',
    },
    searched: map['searched'] != 0,
    visited: map['visited'] == 1,
    saved: map['saved'] == 1,
    savedOrder: switch (map['saved_order']) {
      final int order => order,
      _ => 0,
    },
  );

  Map<String, Object> toMap() => {
    'query': query,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'search_count': searchCount,
    'type': ?queryType?.name,
    'booru_type_name': booruTypeName,
    'site_url': siteUrl,
    'searched': searched ? 1 : 0,
    'visited': visited ? 1 : 0,
    'saved': saved ? 1 : 0,
    'saved_order': savedOrder,
  };

  @override
  final String query;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int searchCount;
  @override
  final QueryType? queryType;
  final String booruTypeName;
  final String siteUrl;

  /// Shown in the search history.
  final bool searched;

  /// Shown in the recently opened tags.
  final bool visited;

  /// Pinned as a saved search.
  final bool saved;

  /// Position among the saved searches, smallest first. Set when saving and
  /// changed only by reordering, so searching again doesn't move it.
  final int savedOrder;

  SearchHistory copyWith({
    String? query,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? searchCount,
    QueryType? Function()? queryType,
    String? booruTypeName,
    String? siteUrl,
    bool? searched,
    bool? visited,
    bool? saved,
    int? savedOrder,
  }) => SearchHistory(
    searched: searched ?? this.searched,
    visited: visited ?? this.visited,
    saved: saved ?? this.saved,
    savedOrder: savedOrder ?? this.savedOrder,
    query: query ?? this.query,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    searchCount: searchCount ?? this.searchCount,
    queryType: queryType != null ? queryType() : this.queryType,
    booruTypeName: booruTypeName ?? this.booruTypeName,
    siteUrl: siteUrl ?? this.siteUrl,
  );

  @override
  List<Object?> get props => [
    query,
    createdAt,
    updatedAt,
    searchCount,
    queryType,
    booruTypeName,
    siteUrl,
    searched,
    visited,
    saved,
    savedOrder,
  ];
}
