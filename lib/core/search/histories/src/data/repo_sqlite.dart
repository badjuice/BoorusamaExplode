// Package imports:
import 'package:flutter_sqlite3_migration/flutter_sqlite3_migration.dart';
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import '../../../../../foundation/database/utils.dart';
import '../../../selected_tags/types.dart';
import '../types/search_history.dart';
import '../types/search_history_repository.dart';

const _kSearchHistoryVersion = 2;

class SearchHistoryRepositorySqlite
    with DatabaseUtilsMixin
    implements SearchHistoryRepository {
  SearchHistoryRepositorySqlite({required this.db});

  @override
  final Database db;

  void close() => db.close();

  void initialize() {
    _createTableIfNotExists();
    DbMigrationManager.create(
      db: db,
      targetVersion: _kSearchHistoryVersion,
      migrations: [
        BasicMigration(
          version: 1,
          description:
              'Separate typed searches from opened tags, saved searches',
          onUp: (context) {
            context
              ..execute(
                'ALTER TABLE $kSearchHistoryTable '
                'ADD COLUMN searched INTEGER NOT NULL DEFAULT 1',
              )
              ..execute(
                'ALTER TABLE $kSearchHistoryTable '
                'ADD COLUMN visited INTEGER NOT NULL DEFAULT 0',
              )
              ..execute(
                'ALTER TABLE $kSearchHistoryTable '
                'ADD COLUMN saved INTEGER NOT NULL DEFAULT 0',
              );
          },
        ),
        BasicMigration(
          version: 2,
          description: 'Keep saved searches in their own order',
          onUp: (context) {
            context
              ..execute(
                'ALTER TABLE $kSearchHistoryTable '
                'ADD COLUMN saved_order INTEGER NOT NULL DEFAULT 0',
              )
              // Keeps the order they showed in before: latest used first.
              ..execute(
                'UPDATE $kSearchHistoryTable SET saved_order = '
                '(SELECT COUNT(*) FROM $kSearchHistoryTable AS o '
                'WHERE o.saved = 1 AND o.updated_at > '
                '$kSearchHistoryTable.updated_at) '
                'WHERE saved = 1',
              );
          },
        ),
      ],
    ).runMigrations();
  }

  void _createTableIfNotExists() {
    db
      ..execute('''
    CREATE TABLE IF NOT EXISTS $kSearchHistoryTable (
      id INTEGER PRIMARY KEY,
      query TEXT NOT NULL,
      type TEXT NOT NULL,
      booru_type_name TEXT NOT NULL,
      site_url TEXT NOT NULL, 
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      search_count INTEGER DEFAULT 1,
      UNIQUE(query, type)
    );
  ''')
      ..execute('''
    CREATE INDEX IF NOT EXISTS idx_search_history_updated_at 
    ON $kSearchHistoryTable (updated_at);
  ''');
  }

  @override
  Future<List<SearchHistory>> getHistories() async {
    final result = db.select(
      'SELECT * FROM $kSearchHistoryTable ORDER BY updated_at DESC',
    );

    return result.map((row) {
      return SearchHistory(
        searched: row['searched'] != 0,
        visited: row['visited'] == 1,
        saved: row['saved'] == 1,
        savedOrder: switch (row['saved_order']) {
          final int order => order,
          _ => 0,
        },
        query: row['query'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          row['created_at'] as int,
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          row['updated_at'] as int,
        ),
        searchCount: row['search_count'] as int,
        queryType: parseQueryType(row['type'] as String?),
        booruTypeName: row['booru_type_name'] as String,
        siteUrl: row['site_url'] as String,
      );
    }).toList();
  }

  @override
  Future<List<SearchHistory>> addHistory(
    String query, {
    required QueryType queryType,
    required String booruTypeName,
    required String siteUrl,
    HistorySource source = HistorySource.search,
  }) {
    if (query.isEmpty) return getHistories();

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final searched = source == HistorySource.search ? 1 : 0;
    final visited = source == HistorySource.navigation ? 1 : 0;

    transaction(() {
      db.execute(
        '''
        INSERT INTO $kSearchHistoryTable (query, created_at, updated_at, search_count, type, booru_type_name, site_url, searched, visited)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(query, type) DO UPDATE SET
          search_count = search_count + 1,
          updated_at = ?,
          searched = MAX(searched, ?),
          visited = MAX(visited, ?)
        ''',
        [
          query,
          now,
          now,
          1,
          queryType.name,
          booruTypeName,
          siteUrl,
          searched,
          visited,
          now,
          searched,
          visited,
        ],
      );
    });

    return getHistories();
  }

  @override
  Future<List<SearchHistory>> removeHistory(SearchHistory history) {
    transaction(() {
      db.execute(
        'DELETE FROM $kSearchHistoryTable WHERE query = ? AND type = ?',
        [history.query, history.queryType?.name],
      );
    });

    return getHistories();
  }

  @override
  Future<List<SearchHistory>> setSaved(SearchHistory history, bool saved) {
    transaction(() {
      // A new saved search goes to the top of the saved list.
      db.execute(
        'UPDATE $kSearchHistoryTable SET saved = ?, saved_order = CASE '
        'WHEN ? = 1 AND saved = 0 THEN (SELECT COALESCE(MIN(saved_order), 0) '
        '- 1 FROM $kSearchHistoryTable WHERE saved = 1) '
        'ELSE saved_order END '
        'WHERE query = ? AND type = ?',
        [
          if (saved) 1 else 0,
          if (saved) 1 else 0,
          history.query,
          history.queryType?.name,
        ],
      );
    });

    return getHistories();
  }

  @override
  Future<List<SearchHistory>> reorderSaved(List<SearchHistory> saved) {
    transaction(() {
      for (final (i, history) in saved.indexed) {
        db.execute(
          'UPDATE $kSearchHistoryTable SET saved_order = ? '
          'WHERE query = ? AND type = ?',
          [i, history.query, history.queryType?.name],
        );
      }
    });

    return getHistories();
  }

  @override
  Future<bool> clearAll() async {
    transaction(() {
      db.execute('DELETE FROM $kSearchHistoryTable');
    });
    return true;
  }
}
