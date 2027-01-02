// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../downloads/history/providers.dart';
import '../types/download_stats.dart';

/// Stats over the download history, with sizes read from the files on the
/// phone. Nothing is asked from the sites.
final downloadStatsProvider = FutureProvider.autoDispose<DownloadStats>((
  ref,
) async {
  final repo = await ref.watch(downloadedPostRepoProvider.future);
  final posts = await repo.getAll();
  final sizes = <String, int>{};

  for (final path in posts.map((p) => p.filePath).nonNulls) {
    try {
      final stat = await FileStat.stat(path);
      if (stat.type == FileSystemEntityType.file) sizes[path] = stat.size;
    } on FileSystemException {
      // Moved or deleted since; counted without a size.
    }
  }

  return DownloadStats.from(
    posts,
    sizeOf: (p) => switch (p.filePath) {
      final path? => sizes[path],
      null => null,
    },
  );
});
