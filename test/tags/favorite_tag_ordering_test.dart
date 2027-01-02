// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/tags/favorites/types.dart';

FavoriteTag _tag(String name) => FavoriteTag(
  name: name,
  createdAt: DateTime(2026),
  updatedAt: null,
  labels: null,
);

void main() {
  final info = <String, FavoriteTagInfo>{
    'alice': (category: 'character', postCount: 50),
    'bob_artist': (category: 'Artist', postCount: 900),
    'solo': (category: 'general', postCount: 50),
    'mystery': (category: '', postCount: null),
  };
  final tags = ['solo', 'mystery', 'alice', 'bob_artist', 'a b'].map(_tag);

  test('groups tags by type in tag-list order with unknown types last', () {
    final groups = groupByCategory(tags.toList(), info);

    expect(groups.keys, ['artist', 'character', 'general', '']);
    expect(groups['']!.map((t) => t.name), ['mystery', 'a b']);
  });

  final cases = [
    (
      descending: true,
      expected: ['bob_artist', 'alice', 'solo', 'a b', 'mystery'],
    ),
    (
      descending: false,
      expected: ['alice', 'solo', 'bob_artist', 'a b', 'mystery'],
    ),
  ];
  for (final c in cases) {
    test(
      'orders by post count ${c.descending ? 'high to low' : 'low to high'} '
      'with ties by name and unknown counts last',
      () {
        final sorted = sortByPostCount(
          tags.toList(),
          info,
          descending: c.descending,
        );

        expect(sorted.map((t) => t.name), c.expected);
      },
    );
  }
}
