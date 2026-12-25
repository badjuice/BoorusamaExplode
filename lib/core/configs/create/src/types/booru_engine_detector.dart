// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:booru_clients/generated.dart';

/// Fetches [path] (with query) relative to the site and returns the body, or
/// null when the request fails or the server answers with an error.
typedef EngineProbeFetch = Future<String?> Function(String path);

class EngineProbe {
  const EngineProbe(this.type, this.path, this.matches);

  final BooruType type;
  final String path;
  final bool Function(String body) matches;
}

Object? _json(String body) {
  try {
    return jsonDecode(body);
  } on FormatException {
    return null;
  }
}

bool _firstHas(Object? data, String key) => switch (data) {
  [final Map<String, dynamic> first, ...] => first.containsKey(key),
  _ => false,
};

/// Ordered so that the APIs with the most specific answers come first.
final engineProbes = <EngineProbe>[
  EngineProbe(
    BooruType.szurubooru,
    '/api/info',
    (body) => switch (_json(body)) {
      final Map<String, dynamic> m =>
        m.containsKey('postCount') && m.containsKey('serverTime'),
      _ => false,
    },
  ),
  EngineProbe(
    BooruType.philomena,
    '/api/v1/json/search/images?q=*&per_page=1',
    (body) => switch (_json(body)) {
      final Map<String, dynamic> m => m['images'] is List && m['total'] is num,
      _ => false,
    },
  ),
  EngineProbe(
    BooruType.e621,
    '/posts.json?limit=1',
    (body) => switch (_json(body)) {
      {'posts': [final Map<String, dynamic> first, ...]} =>
        first['file'] is Map && first['tags'] is Map,
      _ => false,
    },
  ),
  EngineProbe(
    BooruType.danbooru,
    '/posts.json?limit=1',
    (body) => _firstHas(_json(body), 'tag_string'),
  ),
  EngineProbe(
    BooruType.moebooru,
    '/post.json?limit=1',
    (body) => _firstHas(_json(body), 'jpeg_url'),
  ),
  EngineProbe(
    BooruType.hybooru,
    '/api/post?pageSize=1',
    (body) => switch (_json(body)) {
      final Map<String, dynamic> m =>
        m['posts'] is List && m['pageSize'] != null,
      _ => false,
    },
  ),
  EngineProbe(
    BooruType.gelbooruV2,
    '/index.php?page=dapi&s=post&q=index&limit=1&json=1',
    (body) => switch (_json(body)) {
      final List<dynamic> list =>
        list.isEmpty || _firstHas(list, 'file_url') || _firstHas(list, 'tags'),
      {'post': _} || {'@attributes': _} => true,
      _ => RegExp(r'<posts\s[^>]*count=').hasMatch(body),
    },
  ),
  EngineProbe(
    BooruType.shimmie2,
    '/api/danbooru/find_posts?limit=1',
    (body) => RegExp(r'<posts\b').hasMatch(body),
  ),
  EngineProbe(
    BooruType.gelbooruV1,
    '/index.php?page=post&s=list',
    (body) => RegExp(
      'gelbooru|page=post&(amp;)?s=view',
      caseSensitive: false,
    ).hasMatch(body),
  ),
];

class EngineDetection {
  const EngineDetection(this.type, this.path);

  final BooruType type;

  /// The request whose answer identified the engine.
  final String path;
}

/// Tries each probe in order and returns the first engine whose API answers
/// the way that engine does. Requests to the same path are made once.
Future<EngineDetection?> detectBooruEngine(
  EngineProbeFetch fetch, {
  List<EngineProbe>? probes,
}) async {
  final bodies = <String, Future<String?>>{};

  for (final probe in probes ?? engineProbes) {
    final body = await bodies.putIfAbsent(probe.path, () => fetch(probe.path));
    if (body != null && probe.matches(body)) {
      return EngineDetection(probe.type, probe.path);
    }
  }

  return null;
}
