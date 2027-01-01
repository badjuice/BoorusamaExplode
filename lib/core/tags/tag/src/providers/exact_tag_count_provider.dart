// Package imports:
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../cache/persistent/providers.dart';
import '../../../../configs/config/types.dart';
import '../../../../http/client/providers.dart';
import '../types/exact_tag_count.dart';

const _kCachePrefix = 'exact_tag_count:';
const _kMaxAge = Duration(days: 1);

String _key(BooruConfigAuth auth, String tag) =>
    '${Uri.tryParse(auth.url)?.host ?? auth.url}|$tag';

/// Exact counts fetched by the user, kept for a day.
final exactTagCountsProvider =
    NotifierProvider<ExactTagCountsNotifier, Map<String, int>>(
      ExactTagCountsNotifier.new,
    );

/// The exact count of a tag if one was fetched in the last day.
final exactTagCountProvider = Provider.family<int?, (BooruConfigAuth, String)>(
  (ref, arg) => ref.watch(exactTagCountsProvider)[_key(arg.$1, arg.$2)],
);

/// The exact count of a tag, fetched from the search pages when no count
/// from the last day is stored.
final autoExactTagCountProvider = FutureProvider.autoDispose
    .family<int?, (BooruConfigAuth, String)>((ref, arg) {
      if (ref.watch(exactTagCountProvider(arg)) case final count?) {
        return count;
      }
      return ref.read(exactTagCountsProvider.notifier).fetch(arg.$1, arg.$2);
    });

class ExactTagCountsNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() {
    final store = ref.watch(persistentCacheStoreProvider);
    final now = DateTime.now();

    return {
      for (final key in store.keys)
        if (key.startsWith(_kCachePrefix))
          if (store.get(key)?.split('|') case [final count, final at])
            if (DateTime.fromMillisecondsSinceEpoch(int.tryParse(at) ?? 0)
                .add(_kMaxAge)
                .isAfter(now))
              key.substring(_kCachePrefix.length): ?int.tryParse(count),
    };
  }

  /// Counts [tag] from the search pages; null when they could not be read.
  Future<int?> fetch(BooruConfigAuth auth, String tag) async {
    final dio = ref.read(defaultDioProvider(auth));

    Future<String?> page(int offset) async {
      try {
        final response = await dio.get<String>(
          '/index.php',
          queryParameters: {
            'page': 'post',
            's': 'list',
            'tags': tag,
            'pid': offset,
          },
          options: Options(
            responseType: ResponseType.plain,
            headers: {'Referer': auth.url},
          ),
        );
        return response.data;
      } catch (_) {
        return null;
      }
    }

    final count = await countSearchResults(page);
    if (count == null) return null;

    final key = _key(auth, tag);
    state = {...state, key: count};
    await ref
        .read(persistentCacheStoreProvider)
        .put(
          '$_kCachePrefix$key',
          '$count|${DateTime.now().millisecondsSinceEpoch}',
        );
    return count;
  }
}
