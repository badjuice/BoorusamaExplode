// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../../foundation/riverpod/riverpod.dart';
import '../../../../configs/config/types.dart';
import '../../../local/providers.dart';
import '../../../tag/providers.dart';
import '../types/tag_count_loader.dart';

final tagCountLoaderProvider = Provider.family<TagCountLoader, BooruConfigAuth>(
  (ref, config) => TagCountLoader(
    cache: () => ref.read(tagCacheRepositoryProvider.future),
    tags: () => ref.read(tagRepoProvider(config)),
    siteHost: config.url,
  ),
);

/// Post count for a favorite tag; the bool skips the cached count, for tags
/// that were just favorited.
final favoriteTagCountProvider = FutureProvider.autoDispose
    .family<int?, (BooruConfigAuth, String, bool)>((ref, params) {
      final (config, tag, fresh) = params;
      ref.cacheFor(const Duration(minutes: 10));
      return ref.watch(tagCountLoaderProvider(config)).count(tag, fresh: fresh);
    });
