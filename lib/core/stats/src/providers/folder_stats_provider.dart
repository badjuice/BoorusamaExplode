// Dart imports:
import 'dart:isolate';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../foundation/filesystem.dart';
import '../../../configs/manage/providers.dart';
import '../../../downloads/path/types.dart';
import '../../../settings/providers.dart';
import '../types/folder_stats.dart';

/// Stats over the files in the download folders: the app's folder and any
/// profile's own. Read from disk in a background isolate, on demand.
final folderStatsProvider = FutureProvider.autoDispose<FolderStats>((
  ref,
) async {
  final settingsPath = ref.watch(
    settingsProvider.select((s) => s.downloadPath),
  );
  final defaultPath = switch (await tryGetDownloadDirectory(
    ref.watch(appFileSystemProvider),
  )) {
    DownloadDirectorySuccess(:final path) => path,
    DownloadDirectoryFailure() => null,
  };
  final roots = {
    ?settingsPath,
    ?defaultPath,
    for (final c in ref.watch(booruConfigProvider)) ?c.customDownloadLocation,
  }.where((p) => p.isNotEmpty).toList();

  final files = await Isolate.run(() => listFolderFiles(roots));
  return FolderStats.from(files);
});
