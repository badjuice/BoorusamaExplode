// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

// Project imports:
import '../../../configs/config/types.dart';
import '../../../configs/manage/providers.dart';
import '../../../settings/providers.dart';
import '../../path/types.dart';
import '../providers.dart';
import '../types.dart';

final downloadedFolderScanProvider =
    NotifierProvider<DownloadedFolderScanNotifier, void>(
      DownloadedFolderScanNotifier.new,
    );

class DownloadedFolderScanNotifier extends Notifier<void> {
  @override
  void build() {}

  /// Adds files already in the download folder to the downloaded posts.
  Future<int> scan() => rebuildDownloadedFromFolder(ref);
}

typedef ScannedDownload = ({
  String host,
  int postId,
  String path,
  bool isVideo,
});

final _fileName = RegExp(r'^(\d+)_[0-9a-f]{8}\.(\w+)$');
const _videoExtensions = {'mp4', 'webm', 'mkv', 'mov', 'm4v'};

/// Reads a file the app saved as `<site>/.../<post id>_<hash>.<ext>` under
/// [root]. Files named any other way can't be matched to a post.
ScannedDownload? parseDownloadedFile(String root, String path) {
  final relative = p.split(p.relative(path, from: root));
  if (relative.length < 2 || relative.first == '..') return null;
  return switch (_fileName.firstMatch(relative.last)) {
    final match? => switch (int.tryParse(match.group(1)!)) {
      final id? => (
        host: relative.first.toLowerCase(),
        postId: id,
        path: path,
        isVideo: _videoExtensions.contains(match.group(2)!.toLowerCase()),
      ),
      null => null,
    },
    null => null,
  };
}

/// Adds files already in the download folder to the downloaded posts, so a
/// lost download history doesn't hide them or download them again. Returns
/// how many were added.
Future<int> rebuildDownloadedFromFolder(Ref ref) async {
  final root = switch (ref.read(settingsProvider).downloadPath) {
    final path? when path.isNotEmpty => path,
    _ => kDefaultAndroidDownloadPath,
  };
  final dir = Directory(root);
  if (!dir.existsSync()) return 0;

  final sites = <String, String>{
    for (final config in ref.read(booruConfigProvider))
      if (Uri.tryParse(config.auth.url)?.host.toLowerCase() case final host?
          when host.isNotEmpty)
        host: config.auth.url,
  };
  final known = (await ref.read(downloadHistoryProvider.future)).downloaded;
  final repo = await ref.read(downloadedPostRepoProvider.future);

  var added = 0;
  await for (final entry in dir.list(recursive: true, followLinks: false)) {
    if (entry is! File) continue;
    final scanned = parseDownloadedFile(root, entry.path);
    if (scanned == null) continue;
    final siteUrl = sites[scanned.host];
    if (siteUrl == null) continue;
    if (known.contains((siteUrl: siteUrl, postId: scanned.postId))) continue;

    await repo.add(
      DownloadedPost(
        siteUrl: siteUrl,
        postId: scanned.postId,
        downloadedAt: entry.statSync().modified,
        filePath: scanned.path,
        isVideo: scanned.isVideo,
      ),
    );
    added++;
  }

  if (added > 0) ref.invalidate(downloadHistoryProvider);
  return added;
}
