// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/download_manager/src/types/downloaded_query.dart';
import 'package:boorusama/core/downloads/history/types.dart';

DownloadedItem _item(
  int id, {
  String site = 'https://realbooru.com/',
  String path = 'a.jpg',
  String? tags,
  int? size = 10,
  DateTime? at,
}) => (
  post: DownloadedPost(
    siteUrl: site,
    postId: id,
    downloadedAt: at ?? DateTime(2027, 1, 2),
    filePath: path,
    tags: tags,
  ),
  size: size,
);

void main() {
  final items = [
    _item(1234, tags: 'long_hair red_dress', size: 30),
    _item(5678, site: 'https://rule34.xxx/', path: 'b.mp4', size: 90),
    _item(42, path: 'c.gif', size: null),
  ];

  group('search', () {
    final cases = [
      (text: '#12', ids: [1234]),
      (text: 'rule34', ids: [5678]),
      (text: 'red dress', ids: [1234]),
      (text: 'red_dress hair', ids: [1234]),
      (text: 'nothing', ids: <int>[]),
    ];
    for (final c in cases) {
      test('"${c.text}" finds ${c.ids}', () {
        final shown = DownloadedQuery(text: c.text).apply(items);
        expect(shown.map((i) => i.post.postId), c.ids);
      });
    }
  });

  group('kind filter', () {
    final cases = [
      (kind: DownloadedKind.video, ids: [5678]),
      (kind: DownloadedKind.gif, ids: [42]),
      (kind: DownloadedKind.missing, ids: [42]),
      (kind: DownloadedKind.image, ids: [1234]),
    ];
    for (final c in cases) {
      test('${c.kind.name} shows ${c.ids}', () {
        final shown = DownloadedQuery(kind: c.kind).apply(items);
        expect(shown.map((i) => i.post.postId), c.ids);
      });
    }
  });

  test('largest first puts missing files last', () {
    final shown = const DownloadedQuery(
      sort: DownloadedSort.largest,
    ).apply(items);
    expect(shown.map((i) => i.post.postId), [5678, 1234, 42]);
  });

  group('sections', () {
    final now = DateTime(2027, 1, 10, 9);
    final cases = [
      (at: DateTime(2027, 1, 10, 1), section: const SectionToday()),
      (at: DateTime(2027, 1, 9, 23), section: const SectionYesterday()),
      (at: DateTime(2027, 1, 5), section: const SectionThisWeek()),
      (at: DateTime(2026, 12, 31), section: const SectionMonth(2026, 12)),
    ];
    for (final c in cases) {
      test('a download on ${c.at} goes under ${c.section.runtimeType}', () {
        expect(DownloadedSection.of(c.at, now), c.section);
      });
    }

    test('items of the same section stay together', () {
      final grouped = sectionsOf([
        _item(1, at: DateTime(2027, 1, 10)),
        _item(2, at: DateTime(2027, 1, 10)),
        _item(3, at: DateTime(2026, 11, 3)),
      ], now);
      expect(grouped.map((g) => g.$2.length), [2, 1]);
    });
  });
}
