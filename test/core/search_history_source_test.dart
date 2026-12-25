// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import 'package:boorusama/core/search/histories/src/data/repo_sqlite.dart';
import 'package:boorusama/core/search/histories/types.dart';
import 'package:boorusama/core/search/selected_tags/types.dart';

void main() {
  late SearchHistoryRepositorySqlite repo;

  setUp(() {
    repo = SearchHistoryRepositorySqlite(db: sqlite3.openInMemory())
      ..initialize();
  });
  tearDown(() => repo.close());

  Future<SearchHistory> add(String query, HistorySource source) async =>
      (await repo.addHistory(
        query,
        queryType: QueryType.simple,
        booruTypeName: 'gelbooruV2',
        siteUrl: 'realbooru.com',
        source: source,
      )).firstWhere((h) => h.query == query);

  final cases = [
    (source: HistorySource.search, searched: true, visited: false),
    (source: HistorySource.navigation, searched: false, visited: true),
  ];

  for (final c in cases) {
    test('a ${c.source.name} lands in the matching history list', () async {
      final h = await add('cat_ears', c.source);

      expect((h.searched, h.visited), (c.searched, c.visited));
    });
  }

  test('a tag opened and later searched shows in both lists', () async {
    await add('cat_ears', HistorySource.navigation);
    final h = await add('cat_ears', HistorySource.search);

    expect((h.searched, h.visited), (true, true));
  });

  test('a saved search stays saved when searched again', () async {
    final h = await add('cat_ears solo', HistorySource.search);
    await repo.setSaved(h, true);
    final again = await add('cat_ears solo', HistorySource.search);

    expect(again.saved, isTrue);
  });
}
