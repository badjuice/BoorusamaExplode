// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/stats/src/types/download_stats.dart';
import 'package:boorusama/core/stats/src/types/folder_stats.dart';

void main() {
  final cases = [
    (name: 'a.JPG', kind: MediaKind.image),
    (name: 'b.gif', kind: MediaKind.gif),
    (name: 'c.webm', kind: MediaKind.video),
    (name: 'd.json', kind: null),
    (name: 'noext', kind: null),
  ];
  for (final c in cases) {
    test('${c.name} counts as ${c.kind}', () {
      expect(mediaKindOfName(c.name), c.kind);
    });
  }

  test('groups media files by folder and skips other files', () {
    final stats = FolderStats.from(const [
      (folder: 'realbooru.com', name: '1.jpg', size: 100),
      (folder: 'realbooru.com', name: '2.mp4', size: 300),
      (folder: 'realbooru.com', name: '2.json', size: 5),
      (folder: 'rule34.xxx', name: '3.gif', size: 50),
    ]);

    expect(stats.files, 3);
    expect(stats.bytes, 450);
    expect(stats.bytesByFolder['realbooru.com'], 400);
    expect(stats.foldersRanked.first.key, 'realbooru.com');
    expect(stats.byKind, {
      MediaKind.image: 1,
      MediaKind.video: 1,
      MediaKind.gif: 1,
    });
  });
}
