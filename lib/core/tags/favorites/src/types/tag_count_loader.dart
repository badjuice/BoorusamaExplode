// Dart imports:
import 'dart:async';

// Package imports:
import 'package:clock/clock.dart';

// Project imports:
import '../../../local/types.dart';
import '../../../tag/types.dart';

/// Looks up post counts for tags, reusing recent counts from the tag cache
/// and asking the site for the rest in one request per batch.
class TagCountLoader {
  TagCountLoader({
    required this.cache,
    required this.tags,
    required this.siteHost,
    this.maxAge = const Duration(days: 1),
    this.batchDelay = const Duration(milliseconds: 50),
  });

  final Future<TagCacheRepository> Function() cache;
  final TagRepository Function() tags;
  final String siteHost;
  final Duration maxAge;
  final Duration batchDelay;

  final _pending = <String, Completer<int?>>{};
  final _fresh = <String>{};
  Timer? _timer;

  /// The tag's post count, or null when the site doesn't know it. A [fresh]
  /// lookup skips the cached count.
  Future<int?> count(String tag, {bool fresh = false}) {
    if (fresh) _fresh.add(tag);
    final completer = _pending.putIfAbsent(tag, Completer.new);
    _timer ??= Timer(batchDelay, _flush);
    return completer.future;
  }

  Future<void> _flush() async {
    _timer = null;
    final batch = Map.of(_pending);
    final fresh = Set.of(_fresh);
    _pending.clear();
    _fresh.clear();

    final known = <String, int>{};
    final recent = <String>{};
    try {
      final repo = await cache();
      final result = await repo.resolveTags(siteHost, batch.keys.toList());
      final now = clock.now().toUtc();
      for (final tag in result.found) {
        if (tag.postCount case final count? when count > 0) {
          known[tag.tagName] = count;
          if (tag.updatedAt case final at?
              when now.difference(at) < maxAge &&
                  !fresh.contains(tag.tagName)) {
            recent.add(tag.tagName);
          }
        }
      }

      final missing = {
        for (final name in batch.keys)
          if (!recent.contains(name)) name,
      };
      if (missing.isNotEmpty) {
        final fetched = await _fetch(missing);
        for (final tag in fetched) {
          if (tag.postCount > 0) known[tag.name] = tag.postCount;
        }
        if (fetched.isNotEmpty) {
          await repo.saveTagsBatch([
            for (final tag in fetched)
              TagInfo.fromTag(siteHost: siteHost, tag: tag),
          ]);
        }
      }
    } catch (_) {
      // Counts are extra information; a failed lookup just leaves them out.
    }

    for (final MapEntry(key: name, value: completer) in batch.entries) {
      completer.complete(known[name]);
    }
  }

  Future<List<Tag>> _fetch(Set<String> names) async {
    try {
      return await tags().getTagsByName(names, 1);
    } catch (_) {
      return const [];
    }
  }
}
