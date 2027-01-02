// Project imports:
import 'favorite_tag.dart';

typedef FavoriteTagInfo = ({String category, int? postCount});

const _kCategoryOrder = [
  'artist',
  'copyright',
  'character',
  'species',
  'general',
  'meta',
];

/// Tags by their type on the site, in the usual tag-list order; tags with no
/// known type, raw queries included, come last under an empty key.
Map<String, List<FavoriteTag>> groupByCategory(
  List<FavoriteTag> tags,
  Map<String, FavoriteTagInfo> info,
) {
  final groups = <String, List<FavoriteTag>>{};
  for (final tag in tags) {
    final category = info[tag.name]?.category.toLowerCase() ?? '';
    groups.putIfAbsent(category, () => []).add(tag);
  }

  int rank(String c) => switch (_kCategoryOrder.indexOf(c)) {
    -1 => c.isEmpty ? 1 << 20 : _kCategoryOrder.length,
    final i => i,
  };

  final keys = groups.keys.toList()
    ..sort(
      (a, b) => switch (rank(a).compareTo(rank(b))) {
        0 => a.compareTo(b),
        final c => c,
      },
    );

  return {for (final k in keys) k: groups[k]!};
}

/// Tags by post count; tags whose count isn't known yet go last, by name.
List<FavoriteTag> sortByPostCount(
  List<FavoriteTag> tags,
  Map<String, FavoriteTagInfo> info, {
  required bool descending,
}) => tags.toList()
  ..sort((a, b) {
    final (ca, cb) = (info[a.name]?.postCount, info[b.name]?.postCount);
    return switch ((ca, cb)) {
      (final x?, final y?) when x != y =>
        descending ? y.compareTo(x) : x.compareTo(y),
      (null, _?) => 1,
      (_?, null) => -1,
      _ => a.name.compareTo(b.name),
    };
  });
