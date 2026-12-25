// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/tags/tag/src/types/exact_tag_count.dart';

String _page(int thumbs, {List<int> pagination = const []}) => [
  for (var i = 0; i < thumbs; i++)
    '<a id="p${1000 + i}" href="index.php?page=post&amp;s=view&amp;id=${1000 + i}">',
  for (final pid in pagination)
    '<a href="?page=post&amp;s=list&amp;tags=x&amp;pid=$pid">',
].join();

void main() {
  final cases = [
    (name: 'a single page', pages: {0: _page(17)}, count: 17),
    (
      name: 'phone-sized pages of 21',
      pages: {
        0: _page(21, pagination: [21, 42, 84]),
        84: _page(14),
      },
      count: 98,
    ),
    (
      name: 'desktop pages of 42',
      pages: {
        0: _page(42, pagination: [42, 84]),
        84: _page(3),
      },
      count: 87,
    ),
  ];

  for (final c in cases) {
    test('counts the posts of ${c.name}', () async {
      final count = await countSearchResults((offset) async => c.pages[offset]);

      expect(count, c.count);
    });
  }

  test('gives no count when the last page cannot be loaded', () async {
    final count = await countSearchResults(
      (offset) async => offset == 0 ? _page(21, pagination: [21]) : null,
    );

    expect(count, isNull);
  });
}
