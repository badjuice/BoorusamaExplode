// Dart imports:
import 'dart:async';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../configs/config/types.dart';
import '../../../configs/manage/providers.dart';
import '../../../downloads/downloader/providers.dart';
import '../../../posts/post/providers.dart';
import '../../../posts/post/types.dart';
import '../../../settings/providers.dart';
import '../data/link_import.dart';

typedef PostLinkQueueResult = ({int queued, int missing, int noProfile});

final postLinkQueueProvider = NotifierProvider<PostLinkQueueNotifier, void>(
  PostLinkQueueNotifier.new,
);

/// Looks up posts by site and number and queues them as a bulk download
/// under the profile for that site.
class PostLinkQueueNotifier extends Notifier<void> {
  @override
  void build() {}

  Future<PostLinkQueueResult> queue(List<ImportedPostLink> links) async {
    final configs = ref.read(booruConfigProvider);
    final pause = Duration(
      milliseconds: ref.read(settingsProvider).bulkLookupDelayMs,
    );

    final byConfig = <BooruConfig, List<int>>{};
    var noProfile = 0;
    for (final link in links) {
      final config = configs
          .where((c) => Uri.tryParse(c.url)?.host.toLowerCase() == link.host)
          .firstOrNull;
      if (config == null) {
        noProfile++;
      } else {
        (byConfig[config] ??= []).add(link.postId);
      }
    }

    var queued = 0;
    var missing = 0;
    for (final MapEntry(key: config, value: ids) in byConfig.entries) {
      final repo = ref.read(postRepoProvider(config.search));
      final posts = <Post>[];
      for (final id in ids) {
        final result = await repo.getPost(NumericPostId(id)).run();
        switch (result.toNullable()) {
          case final post?:
            posts.add(post);
          case null:
            missing++;
        }
        if (pause > Duration.zero) await Future<void>.delayed(pause);
      }
      if (posts.isEmpty) continue;

      final params = ref.read(
        downloadNotifierParamsProvider((config.auth, config.download)),
      );
      // Not awaited: the bulk download keeps looking up file links in the
      // background, and the posts are already listed under Pending.
      unawaited(
        ref.read(downloadNotifierProvider(params).notifier).bulkDownload(posts),
      );
      queued += posts.length;
    }

    return (queued: queued, missing: missing, noProfile: noProfile);
  }

  /// Queues again the posts a killed app left waiting for their file link.
  Future<PostLinkQueueResult?> resumeSaved() async {
    final saved = await ref.read(pendingLookupsProvider.notifier).takeSaved();
    if (saved.isEmpty) return null;

    return queue([
      for (final s in saved)
        if (Uri.tryParse(s.siteUrl)?.host case final host? when host.isNotEmpty)
          (host: host.toLowerCase(), postId: s.postId),
    ]);
  }
}
