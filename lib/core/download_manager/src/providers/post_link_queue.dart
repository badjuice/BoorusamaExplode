// Dart imports:
import 'dart:async';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';

// Project imports:
import '../../../../foundation/loggers.dart';
import '../../../configs/config/types.dart';
import '../../../configs/manage/providers.dart';
import '../../../downloads/background/battery_exemption.dart';
import '../../../downloads/downloader/providers.dart';
import '../../../downloads/downloader/types.dart' show DownloaderMetadata;
import '../../../downloads/history/providers.dart';
import '../../../errors/types.dart';
import '../../../downloads/history/types.dart';
import '../../../posts/post/providers.dart';
import '../../../posts/post/types.dart';
import '../../../settings/providers.dart';
import '../../providers.dart';
import '../../types.dart';
import '../data/link_import.dart';

const _batchSize = 10;

typedef PostLinkQueueResult = ({
  int queued,
  int skipped,
  int missing,
  int noProfile,
});

final postLinkQueueProvider = NotifierProvider<PostLinkQueueNotifier, void>(
  PostLinkQueueNotifier.new,
);

/// Looks up posts by site and number and queues them as a bulk download
/// under the profile for that site.
class PostLinkQueueNotifier extends Notifier<void> {
  @override
  void build() {}

  /// Posts downloaded, waiting for a link, or anywhere in the download list,
  /// by host and post number.
  Set<ImportedPostLink> _knownPosts() {
    final history = ref.read(downloadHistoryProvider).value;
    final updates = ref.read(downloadTaskUpdatesProvider).tasks.values;
    return {
      for (final key in [...?history?.downloaded, ...?history?.pending])
        if (linkHostOf(key.siteUrl) case final host?)
          (host: host, postId: key.postId),
      for (final lookup in ref.read(pendingLookupsProvider))
        if (linkHostOf(lookup.siteUrl) case final host?)
          (host: host, postId: lookup.postId),
      for (final group in updates)
        for (final u in group)
          if (DownloaderMetadata.fromJsonString(u.task.metaData)
              case DownloaderMetadata(:final siteUrl, :final postId?))
            if (linkHostOf(siteUrl) case final host?)
              (host: host, postId: postId),
    };
  }

  /// Queues the links, skipping posts already downloaded or listed unless
  /// skipKnown is false.
  Future<PostLinkQueueResult> queue(
    List<ImportedPostLink> requested, {
    bool skipKnown = true,
  }) async {
    final links = skipKnown
        ? unknownLinks(requested, _knownPosts())
        : requested;
    final skipped = requested.length - links.length;
    if (links.length >= _batchSize) {
      unawaited(
        ref.read(batteryExemptionProvider.notifier).askBeforeLongDownload(),
      );
    }
    final configs = ref.read(booruConfigProvider);
    final settings = ref.read(settingsProvider);
    final pause = Duration(milliseconds: settings.bulkLookupDelayMs);
    final workers = settings.bulkLookupWorkers;
    final logger = ref.read(loggerProvider);

    final byConfig = <BooruConfig, List<int>>{};
    var noProfile = 0;
    for (final link in links) {
      final config = configs
          .where((c) => linkHostOf(c.url) == link.host)
          .firstOrNull;
      if (config == null) {
        noProfile++;
      } else {
        (byConfig[config] ??= []).add(link.postId);
      }
    }

    var queued = 0;
    var missing = 0;
    final history = ref.read(downloadHistoryProvider.notifier);

    // Sites are looked up side by side, and posts are queued in small batches
    // as they're found, so a long list shows up in Pending right away instead
    // of after every post of a site has been looked up.
    Future<void> lookUp(BooruConfig config, List<int> ids) async {
      final repo = ref.read(postRepoProvider(config.search));
      final params = ref.read(
        downloadNotifierParamsProvider((config.auth, config.download)),
      );
      final downloader = ref.read(downloadNotifierProvider(params).notifier);
      final gate = ref.read(siteLookupGateProvider(config.auth.url));
      var batch = <Post>[];

      void flush() {
        if (batch.isEmpty) return;
        // Not awaited: the bulk download keeps looking up file links in the
        // background, and the posts are already listed under Pending.
        unawaited(downloader.bulkDownload(batch));
        queued += batch.length;
        batch = [];
      }

      for (final id in ids) {
        final key = (siteUrl: config.auth.url, postId: id);
        // Saved before: no need to ask the site for it.
        if (await history.statusOf(key) == PostDownloadStatus.downloaded) {
          continue;
        }
        Post? found;
        try {
          found = await gate.run(
            () async => switch (await repo.getPost(NumericPostId(id)).run()) {
              Left(value: ServerError(:final httpStatusCode))
                  when isBusyStatus(httpStatusCode) =>
                throw const SiteBusyException(),
              final result => result.toNullable(),
            },
            slots: workers,
            spacing: pause,
            onBusy: (wait, attempt) => logger.warn(
              'Link Import',
              '${config.auth.url} is busy, waiting ${wait.inSeconds}s '
                  '(attempt $attempt) before post $id',
            ),
          );
        } catch (e) {
          logger.error('Link Import', 'Could not look up post $id: $e');
        }
        switch (found) {
          case final post?:
            batch.add(post);
            if (batch.length >= _batchSize) flush();
          case null:
            missing++;
        }
      }
      flush();
    }

    await Future.wait([
      for (final MapEntry(key: config, value: ids) in byConfig.entries)
        lookUp(config, ids),
    ]);

    return (
      queued: queued,
      skipped: skipped,
      missing: missing,
      noProfile: noProfile,
    );
  }

  /// Queues again the posts a killed app left waiting for their file link.
  Future<PostLinkQueueResult?> resumeSaved() async {
    final saved = await ref.read(pendingLookupsProvider.notifier).takeSaved();
    if (saved.isEmpty) return null;

    return queue([
      for (final s in saved)
        if (linkHostOf(s.siteUrl) case final host?)
          (host: host, postId: s.postId),
    ], skipKnown: false);
  }
}
