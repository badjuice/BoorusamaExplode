// Package imports:
import 'package:booru_clients/generated.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/configs/create/src/types/booru_engine_detector.dart';

void main() {
  final cases = [
    (
      engine: BooruType.szurubooru,
      responses: {'/api/info': '{"postCount": 10, "serverTime": "x"}'},
    ),
    (
      engine: BooruType.philomena,
      responses: {
        '/api/v1/json/search/images?q=*&per_page=1':
            '{"images": [], "total": 0}',
      },
    ),
    (
      engine: BooruType.e621,
      responses: {
        '/posts.json?limit=1': '{"posts": [{"file": {}, "tags": {}}]}',
      },
    ),
    (
      engine: BooruType.danbooru,
      responses: {'/posts.json?limit=1': '[{"id": 1, "tag_string": "a b"}]'},
    ),
    (
      engine: BooruType.moebooru,
      responses: {'/post.json?limit=1': '[{"id": 1, "jpeg_url": "x"}]'},
    ),
    (
      engine: BooruType.gelbooruV2,
      responses: {
        '/index.php?page=dapi&s=post&q=index&limit=1&json=1':
            '[{"id": 1, "file_url": "x", "tags": "a"}]',
      },
    ),
    (
      engine: BooruType.gelbooruV2,
      responses: {
        '/index.php?page=dapi&s=post&q=index&limit=1&json=1':
            '<?xml version="1.0"?><posts count="5" offset="0"></posts>',
      },
    ),
    (
      engine: BooruType.shimmie2,
      responses: {
        '/api/danbooru/find_posts?limit=1': '<posts count="1"><tag/></posts>',
      },
    ),
    (
      engine: BooruType.gelbooruV1,
      responses: {
        '/index.php?page=post&s=list':
            '<a href="index.php?page=post&amp;s=view&amp;id=3">',
      },
    ),
  ];

  for (final c in cases) {
    test('recognizes ${c.engine.displayName} from its API answer', () async {
      final detection = await detectBooruEngine(
        (path) async => c.responses[path],
      );

      expect(detection?.type, c.engine);
    });
  }

  test('finds nothing when no API answers like a known engine', () async {
    final detection = await detectBooruEngine(
      (path) async => '<html><body>Hello</body></html>',
    );

    expect(detection, isNull);
  });

  test('requests a shared path only once', () async {
    final requested = <String>[];
    await detectBooruEngine((path) async {
      requested.add(path);
      return null;
    });

    expect(requested.toSet().length, requested.length);
  });
}
