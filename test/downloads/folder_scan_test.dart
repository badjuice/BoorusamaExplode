// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/downloads/history/src/folder_scan.dart';

void main() {
  const root = '/storage/emulated/0/Pictures/BoorusamaExplode';

  final cases = [
    (
      path: '$root/realbooru.com/939346_808e80af.mp4',
      expected: (host: 'realbooru.com', postId: 939346, video: true),
    ),
    (
      path: '$root/rule34.xxx/videos/19768082_0930f370.png',
      expected: (host: 'rule34.xxx', postId: 19768082, video: false),
    ),
    (path: '$root/booru.example/long tag name.jpg', expected: null),
    (path: '$root/19768082_0930f370.png', expected: null),
    (path: '/storage/emulated/0/Download/1_0930f370.png', expected: null),
  ];
  for (final c in cases) {
    test('reads ${c.path} as ${c.expected}', () {
      final scanned = parseDownloadedFile(root, c.path);
      expect(
        switch (scanned) {
          final s? => (host: s.host, postId: s.postId, video: s.isVideo),
          null => null,
        },
        c.expected,
      );
    });
  }
}
