// Dart imports:
import 'dart:async';
import 'dart:convert';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

// Project imports:
import '../../../../../foundation/filesystem.dart';

typedef PendingLookup = ({String siteUrl, int postId});

/// Bulk-download posts still waiting for their file link. They live only in
/// the app until the link is known, so they are kept in a file to be queued
/// again when the app was killed first.
final pendingLookupsProvider =
    NotifierProvider<PendingLookupsNotifier, Set<PendingLookup>>(
      PendingLookupsNotifier.new,
    );

const _kFileName = 'pending_lookups.json';

class PendingLookupsNotifier extends Notifier<Set<PendingLookup>> {
  Timer? _saveTimer;

  @override
  Set<PendingLookup> build() {
    ref.onDispose(() => _saveTimer?.cancel());
    return const {};
  }

  void addAll(Iterable<PendingLookup> items) {
    state = {...state, ...items};
    _scheduleSave();
  }

  void remove(PendingLookup item) {
    if (!state.contains(item)) return;
    state = {...state}..remove(item);
    _scheduleSave();
  }

  /// Reads what a previous run left and forgets it; the caller queues it
  /// again, which records it anew.
  Future<List<PendingLookup>> takeSaved() async {
    final path = await _path();
    final fs = ref.read(appFileSystemProvider);
    final text = await fs.readStringIfExists(path);
    if (text == null || text.isEmpty) return const [];

    final saved = parsePendingLookups(text);
    await fs.writeString(path, '[]');
    return saved;
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 1), () => unawaited(_save()));
  }

  Future<void> _save() async {
    final items = [
      for (final i in state) {'siteUrl': i.siteUrl, 'postId': i.postId},
    ];
    try {
      await ref
          .read(appFileSystemProvider)
          .writeString(await _path(), jsonEncode(items));
    } catch (_) {
      // Best effort: losing this only means a manual retry after a kill.
    }
  }

  Future<String> _path() async => p.join(
    await ref.read(appFileSystemProvider).getAppStoragePath(),
    _kFileName,
  );
}

List<PendingLookup> parsePendingLookups(String text) {
  try {
    return switch (jsonDecode(text)) {
      final List<dynamic> list => [
        for (final item in list)
          if (item case {
            'siteUrl': final String siteUrl,
            'postId': final int postId,
          })
            (siteUrl: siteUrl, postId: postId),
      ],
      _ => const [],
    };
  } on FormatException {
    return const [];
  }
}
