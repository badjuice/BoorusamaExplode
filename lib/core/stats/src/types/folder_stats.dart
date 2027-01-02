// Dart imports:
import 'dart:io';

// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import 'download_stats.dart';

typedef FolderFile = ({String folder, String name, int size});

/// What the download folders hold right now, files the app lost track of
/// included.
class FolderStats extends Equatable {
  const FolderStats({
    required this.files,
    required this.bytes,
    required this.byKind,
    required this.byFolder,
    required this.bytesByFolder,
  });

  factory FolderStats.from(Iterable<FolderFile> files) {
    final byKind = <MediaKind, int>{};
    final byFolder = <String, int>{};
    final bytesByFolder = <String, int>{};
    var count = 0;
    var bytes = 0;

    for (final f in files) {
      final kind = mediaKindOfName(f.name);
      if (kind == null) continue;
      count++;
      bytes += f.size;
      byKind.update(kind, (n) => n + 1, ifAbsent: () => 1);
      byFolder.update(f.folder, (n) => n + 1, ifAbsent: () => 1);
      bytesByFolder.update(f.folder, (n) => n + f.size, ifAbsent: () => f.size);
    }

    return FolderStats(
      files: count,
      bytes: bytes,
      byKind: byKind,
      byFolder: byFolder,
      bytesByFolder: bytesByFolder,
    );
  }

  final int files;
  final int bytes;
  final Map<MediaKind, int> byKind;
  final Map<String, int> byFolder;
  final Map<String, int> bytesByFolder;

  List<MapEntry<String, int>> get foldersRanked =>
      byFolder.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

  @override
  List<Object?> get props => [files, bytes, byKind, byFolder, bytesByFolder];
}

const _imageExtensions = {'jpg', 'jpeg', 'png', 'webp', 'avif', 'bmp', 'jxl'};
const _videoExtensions = {'mp4', 'webm', 'mkv', 'mov', 'm4v', 'avi'};

/// The media kind a file name says, or null for sidecars and other files.
MediaKind? mediaKindOfName(String name) {
  final dot = name.lastIndexOf('.');
  final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  return switch (ext) {
    'gif' => MediaKind.gif,
    final e when _videoExtensions.contains(e) => MediaKind.video,
    final e when _imageExtensions.contains(e) => MediaKind.image,
    _ => null,
  };
}

/// Lists the files under [roots], each under the first folder below its
/// root (the site folder for the default layout). Meant for a background
/// isolate: it blocks while it walks the folders.
List<FolderFile> listFolderFiles(List<String> roots) {
  final files = <FolderFile>[];
  final seen = <String>{};
  for (final root in roots) {
    final dir = Directory(root);
    if (!dir.existsSync()) continue;
    final base = dir.absolute.path;
    try {
      for (final entity in dir.listSync(recursive: true, followLinks: false)) {
        if (entity is! File || !seen.add(entity.path)) continue;
        final relative = entity.path.substring(base.length);
        final parts = relative.split(Platform.pathSeparator)
          ..removeWhere((p) => p.isEmpty);
        try {
          files.add((
            folder: parts.length > 1 ? parts.first : '',
            name: parts.last,
            size: entity.lengthSync(),
          ));
        } on FileSystemException {
          // Removed while listing.
        }
      }
    } on FileSystemException {
      // A folder the app can no longer read.
    }
  }
  return files;
}
