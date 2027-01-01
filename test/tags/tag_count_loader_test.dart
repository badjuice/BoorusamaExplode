// Package imports:
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/tags/categories/types.dart';
import 'package:boorusama/core/tags/favorites/src/types/tag_count_loader.dart';
import 'package:boorusama/core/tags/local/types.dart';
import 'package:boorusama/core/tags/tag/types.dart';

const _host = 'https://site.test';
final _now = DateTime.utc(2027);

class _Cache implements TagCacheRepository {
  _Cache(this.tags);

  final Map<String, CachedTag> tags;
  final saved = <TagInfo>[];

  @override
  Future<TagResolutionResult> resolveTags(
    String siteHost,
    List<String> tagNames,
  ) async => TagResolutionResult(
    found: [
      for (final n in tagNames) ?tags[n],
    ],
    missing: [
      for (final n in tagNames)
        if (!tags.containsKey(n)) n,
    ],
  );

  @override
  Future<void> saveTagsBatch(List<TagInfo> tagInfos) async =>
      saved.addAll(tagInfos);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Site implements TagRepository {
  _Site(this.counts, {this.fails = false});

  final Map<String, int> counts;
  final bool fails;
  final requests = <Set<String>>[];

  @override
  Future<List<Tag>> getTagsByName(
    Set<String> tags,
    int page, {
    CancelToken? cancelToken,
  }) async {
    requests.add(tags);
    if (fails) throw Exception('offline');
    return [
      for (final t in tags)
        if (counts[t] case final c?)
          Tag(name: t, category: TagCategory.general(), postCount: c),
    ];
  }
}

CachedTag _cached(String name, int count, Duration age) => CachedTag(
  siteHost: _host,
  tagName: name,
  category: 'general',
  postCount: count,
  updatedAt: _now.subtract(age),
);

void main() {
  Future<List<int?>> load(
    _Cache cache,
    _Site site,
    List<String> names, {
    bool fresh = false,
  }) => withClock(Clock.fixed(_now), () {
    final loader = TagCountLoader(
      cache: () async => cache,
      tags: () => site,
      siteHost: _host,
      batchDelay: Duration.zero,
    );
    return Future.wait([
      for (final n in names) loader.count(n, fresh: fresh),
    ]);
  });

  test('uses a recent cached count without asking the site', () async {
    final cache = _Cache({'a': _cached('a', 12, const Duration(hours: 1))});
    final site = _Site({'a': 99});

    expect(await load(cache, site, ['a']), [12]);
    expect(site.requests, isEmpty);
  });

  test(
    'asks the site once for every missing or old count and saves them',
    () async {
      final cache = _Cache({'old': _cached('old', 5, const Duration(days: 3))});
      final site = _Site({'old': 7, 'new': 40});

      expect(await load(cache, site, ['old', 'new', 'unknown']), [7, 40, null]);
      expect(site.requests, [
        {'old', 'new', 'unknown'},
      ]);
      expect(
        cache.saved.map((t) => t.tagName),
        unorderedEquals(['old', 'new']),
      );
    },
  );

  test('a fresh lookup asks the site even when the cache is recent', () async {
    final cache = _Cache({'a': _cached('a', 12, const Duration(minutes: 1))});
    final site = _Site({'a': 13});

    expect(await load(cache, site, ['a'], fresh: true), [13]);
  });

  test('keeps the cached count when the site fails', () async {
    final cache = _Cache({'a': _cached('a', 5, const Duration(days: 3))});
    final site = _Site({}, fails: true);

    expect(await load(cache, site, ['a', 'b']), [5, null]);
  });
}
