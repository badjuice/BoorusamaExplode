// Dart imports:
import 'dart:async';

// Package imports:
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';

// Project imports:
import '../../../../foundation/loggers.dart';
import '../../../../foundation/networking/network_provider.dart';
import '../../../bookmarks/providers.dart';
import '../../../bookmarks/types.dart';
import '../../../cache/providers.dart';
import '../../../configs/config/types.dart';
import '../../../configs/manage/providers.dart';
import '../../../downloads/downloader/providers.dart';
import '../../../downloads/history/providers.dart';
import '../../../downloads/history/types.dart';
import '../../../errors/types.dart';
import '../../../posts/post/providers.dart';
import '../../../posts/post/types.dart';
import '../../../stats/types.dart' show siteNameOf;

const _kOnKey = 'tag_backfill_on';

/// Time between two lookups of the same site.
const kTagBackfillSpacing = Duration(seconds: 4);

enum TagBackfillPhase { idle, running, waitingForWifi, paused, done }

class TagBackfillState extends Equatable {
  const TagBackfillState({
    this.phase = TagBackfillPhase.idle,
    this.left = 0,
    this.filled = 0,
    this.notFound = 0,
    this.failed = 0,
    this.saved = 0,
  });

  final TagBackfillPhase phase;

  /// Posts still without tags.
  final int left;
  final int filled;
  final int notFound;
  final int failed;

  /// Bumped after every batch written, so lists reload now and then instead
  /// of after every post.
  final int saved;

  bool get active =>
      phase == TagBackfillPhase.running ||
      phase == TagBackfillPhase.waitingForWifi;

  TagBackfillState copyWith({
    TagBackfillPhase? phase,
    int? left,
    int? filled,
    int? notFound,
    int? failed,
    int? saved,
  }) => TagBackfillState(
    phase: phase ?? this.phase,
    left: left ?? this.left,
    filled: filled ?? this.filled,
    notFound: notFound ?? this.notFound,
    failed: failed ?? this.failed,
    saved: saved ?? this.saved,
  );

  @override
  List<Object?> get props => [phase, left, filled, notFound, failed, saved];
}

/// Fills in the tags of posts saved before tags were kept: first from
/// bookmarks, with no requests, then one post at a time from its site,
/// through the same per-site gate as link imports. Wi-Fi only, resumes after
/// a restart until stopped.
final tagBackfillProvider =
    NotifierProvider<TagBackfillNotifier, TagBackfillState>(
      TagBackfillNotifier.new,
    );

class TagBackfillNotifier extends Notifier<TagBackfillState> {
  var _generation = 0;

  @override
  TagBackfillState build() => const TagBackfillState();

  /// Starts again if it was left running when the app closed.
  void resumeIfWanted() {
    try {
      if (ref.read(miscDataStoreProvider).get(_kOnKey) == 'true') {
        unawaited(start());
      }
    } catch (_) {
      // No stored settings yet, as in tests.
    }
  }

  Future<void> start() async {
    if (state.active) return;
    final generation = ++_generation;
    await ref.read(miscDataStoreProvider).put(_kOnKey, 'true');
    state = state.copyWith(phase: TagBackfillPhase.running);
    try {
      await _run(generation);
    } catch (e) {
      _logger.error('Tags', 'Rebuilding tags stopped: $e');
      if (generation == _generation) {
        state = state.copyWith(phase: TagBackfillPhase.paused);
      }
    }
  }

  Future<void> pause() async {
    _generation++;
    await ref.read(miscDataStoreProvider).put(_kOnKey, 'false');
    state = state.copyWith(phase: TagBackfillPhase.paused);
  }

  Logger get _logger => ref.read(loggerProvider);

  Future<void> _run(int generation) async {
    bool stopped() => generation != _generation;
    final repo = await ref.read(downloadedPostRepoProvider.future);
    var missing = [
      for (final p in await repo.getAll())
        if (p.tags == null) p,
    ];
    state = state.copyWith(left: missing.length);

    missing = await _fillFromBookmarks(repo, missing);
    if (stopped()) return;

    final configs = ref.read(booruConfigProvider);
    var sinceSave = 0;
    for (final post in missing) {
      if (stopped()) return;
      await _waitForWifi(stopped);
      if (stopped()) return;

      final config = _configFor(configs, post.siteUrl);
      final tags = switch (config) {
        null => null,
        final c => await _lookUp(c, post.postId),
      };
      switch (tags) {
        case _Found(:final value):
          await repo.setTags(post.key, value);
          state = state.copyWith(filled: state.filled + 1);
        case _Gone():
          await repo.setTags(post.key, '');
          state = state.copyWith(notFound: state.notFound + 1);
        case _Failed() || null:
          state = state.copyWith(failed: state.failed + 1);
      }
      state = state.copyWith(left: state.left - 1);
      if (++sinceSave >= 50) {
        sinceSave = 0;
        state = state.copyWith(saved: state.saved + 1);
      }
    }

    if (stopped()) return;
    await ref.read(miscDataStoreProvider).put(_kOnKey, 'false');
    state = state.copyWith(
      phase: TagBackfillPhase.done,
      saved: state.saved + 1,
    );
    _logger.info(
      'Tags',
      'Rebuilt tags: ${state.filled} filled, ${state.notFound} gone from '
          'their site, ${state.failed} failed',
    );
  }

  Future<List<DownloadedPost>> _fillFromBookmarks(
    DownloadedPostRepository repo,
    List<DownloadedPost> missing,
  ) async {
    final bookmarks = await (await ref.read(bookmarkRepoProvider.future))
        .getAllBookmarksOrEmpty(
          imageUrlResolver: (booruId) =>
              ref.read(bookmarkUrlResolverProvider(booruId)),
        );
    final tagsOf = <(String, int), String>{
      for (final b in bookmarks)
        if ((int.tryParse(b.sitePostId ?? '') ?? b.postId, b.tags)
            case (
              final id?,
              final tags,
            )
            when tags.isNotEmpty)
          (siteNameOf(b.sourceUrl), id): tags.join(' '),
    };

    final left = <DownloadedPost>[];
    var filled = 0;
    for (final post in missing) {
      switch (tagsOf[(siteNameOf(post.siteUrl), post.postId)]) {
        case final tags?:
          await repo.setTags(post.key, tags);
          filled++;
        case null:
          left.add(post);
      }
    }
    state = state.copyWith(
      filled: state.filled + filled,
      left: left.length,
      saved: state.saved + 1,
    );
    return left;
  }

  BooruConfig? _configFor(List<BooruConfig> configs, String siteUrl) {
    final site = siteNameOf(siteUrl);
    return configs.where((c) => siteNameOf(c.url) == site).firstOrNull;
  }

  Future<_Result> _lookUp(BooruConfig config, int id) async {
    final repo = ref.read(postRepoProvider(config.search));
    final gate = ref.read(siteLookupGateProvider(config.auth.url));
    try {
      final post = await gate.run(
        () async => switch (await repo
            .getPost(NumericPostId(id), options: PostFetchOptions.raw)
            .run()) {
          Left(value: ServerError(:final httpStatusCode))
              when isBusyStatus(httpStatusCode) =>
            throw const SiteBusyException(),
          final result => result,
        },
        slots: 1,
        spacing: kTagBackfillSpacing,
        onBusy: (wait, attempt) => _logger.warn(
          'Tags',
          '${config.auth.url} is busy, waiting ${wait.inSeconds}s '
              '(attempt $attempt)',
        ),
      );
      return switch (post) {
        Right(value: final p?) when p.tags.isNotEmpty => _Found(
          p.tags.join(' '),
        ),
        Right() => const _Gone(),
        Left(value: ServerError(httpStatusCode: 404)) => const _Gone(),
        Left() => const _Failed(),
      };
    } catch (e) {
      _logger.warn('Tags', 'Could not look up post $id: $e');
      return const _Failed();
    }
  }

  Future<void> _waitForWifi(bool Function() stopped) async {
    while (!stopped()) {
      final connections = await _connections();
      if (connections.contains(ConnectivityResult.wifi) ||
          connections.contains(ConnectivityResult.ethernet)) {
        if (state.phase == TagBackfillPhase.waitingForWifi) {
          state = state.copyWith(phase: TagBackfillPhase.running);
        }
        return;
      }
      state = state.copyWith(phase: TagBackfillPhase.waitingForWifi);
      await Future<void>.delayed(const Duration(minutes: 1));
    }
  }

  Future<List<ConnectivityResult>> _connections() async {
    try {
      return await ref.read(currentConnectivityProvider.future);
    } catch (_) {
      return const [];
    }
  }
}

sealed class _Result {
  const _Result();
}

final class _Found extends _Result {
  const _Found(this.value);

  final String value;
}

final class _Gone extends _Result {
  const _Gone();
}

final class _Failed extends _Result {
  const _Failed();
}
