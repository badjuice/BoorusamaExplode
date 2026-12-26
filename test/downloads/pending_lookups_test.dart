// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/downloads/downloader/src/providers/pending_lookups.dart';

void main() {
  final cases = [
    (
      name: 'reads saved posts',
      text: '[{"siteUrl":"https://rule34.xxx/","postId":10061905}]',
      expected: [(siteUrl: 'https://rule34.xxx/', postId: 10061905)],
    ),
    (
      name: 'skips entries with missing or wrong fields',
      text: '[{"siteUrl":"https://a/"},{"postId":"1"},{"siteUrl":"https://b/","postId":2}]',
      expected: [(siteUrl: 'https://b/', postId: 2)],
    ),
    (
      name: 'returns nothing for a damaged file',
      text: '[{"siteUrl":',
      expected: <PendingLookup>[],
    ),
  ];

  for (final c in cases) {
    test(c.name, () {
      expect(parsePendingLookups(c.text), c.expected);
    });
  }
}
