// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../../foundation/riverpod/riverpod.dart';
import '../../../../configs/config/types.dart';
import '../../../local/providers.dart';
import '../../../tag/providers.dart';
import '../types/favorite_tag_ordering.dart';
import '../types/tag_count_loader.dart';

final tagCountLoaderProvider = Provider.family<TagCountLoader, BooruConfigAuth>(
  (ref, config) => TagCountLoader(
    cache: () => ref.read(tagCacheRepositoryProvider.future),
    tags: () => ref.read(tagRepoProvider(config)),
    siteHost: config.url,
  ),
);

/// Category and post count of each plain tag in the newline-joined names,
/// looked up through the count loader so missing ones are fetched and cached.
final favoriteTagInfoProvider = FutureProvider.autoDispose
    .family<Map<String, FavoriteTagInfo>, (BooruConfigAuth, String)>((
      ref,
      params,
    ) async {
      final (config, joined) = params;
      ref.cacheFor(const Duration(minutes: 10));
      final names = [
        for (final n in joined.split('\n'))
          if (n.isNotEmpty && !n.contains(' ')) n,
      ];
      if (names.isEmpty) return const {};

      final loader = ref.watch(tagCountLoaderProvider(config));
      final counts = await Future.wait(names.map(loader.count));
      final cache = await ref.read(tagCacheRepositoryProvider.future);
      final resolved = await cache.resolveTags(config.url, names);
      final categories = {
        for (final t in resolved.found) t.tagName: t.category,
      };

      return {
        for (var i = 0; i < names.length; i++)
          names[i]: (
            category: categories[names[i]] ?? '',
            postCount: counts[i],
          ),
      };
    });

/// Post count for a favorite tag; the bool skips the cached count, for tags
/// that were just favorited.
final favoriteTagCountProvider = FutureProvider.autoDispose
    .family<int?, (BooruConfigAuth, String, bool)>((ref, params) {
      final (config, tag, fresh) = params;
      ref.cacheFor(const Duration(minutes: 10));
      return ref.watch(tagCountLoaderProvider(config)).count(tag, fresh: fresh);
    });
