// Dart imports:
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

// Package imports:
import 'package:cache_manager/cache_manager.dart';
import 'package:path/path.dart' as p;

// Project imports:
import '../../../../foundation/loggers.dart';
import 'video_chunk_store.dart';

const _kTag = 'VideoProxy';

class _ProxySource {
  _ProxySource({
    required this.url,
    required this.headers,
    required this.size,
    required this.contentType,
    required this.store,
  });

  final String url;
  final Map<String, String> headers;
  final int size;
  final String contentType;

  /// Null when the video is over the per-item cache limit; it is then
  /// streamed through without being saved.
  final VideoChunkStore? store;
}

/// Local HTTP server the video player reads from. Each request is answered
/// from saved pieces where possible; missing pieces are fetched from the site
/// in one ranged request per gap and saved, so seeking back plays from disk.
class VideoRangeProxy {
  VideoRangeProxy({
    required this.cacheManager,
    this.logger,
  });

  final VideoCacheManager cacheManager;
  final Logger? logger;

  final _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..autoUncompress = false;
  final _sources = <String, _ProxySource>{};
  final _joining = <String>{};
  Future<HttpServer>? _server;

  Future<HttpServer> _start() => _server ??= () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
    logger?.debug(_kTag, 'Listening on port ${server.port}');
    return server;
  }();

  final _savedRuns = <String, (DateTime, List<(double, double)>)>{};
  final _wholeFiles = <String>{};

  /// Records that [url] plays from a complete file in the cache, without
  /// going through the proxy.
  void markSaved(String url) =>
      _wholeFiles.add(cacheManager.generateCacheKey(url));

  /// Parts of [url] saved on disk, as start and end fractions of the file.
  /// Checked at most twice a second, since each check reads file sizes.
  List<(double, double)> savedFractions(String url) {
    final key = cacheManager.generateCacheKey(url);
    if (_wholeFiles.contains(key)) return const [(0, 1)];
    final store = _sources[key]?.store;
    if (store == null || store.totalSize <= 0) return const [];

    final now = DateTime.now();
    if (_savedRuns[key] case (final at, final runs)
        when now.difference(at) < const Duration(milliseconds: 500)) {
      return runs;
    }

    double fraction(int chunk) => chunk >= store.chunkCount
        ? 1
        : store.chunkStart(chunk) / store.totalSize;

    final runs = <(double, double)>[];
    int? start;
    for (var i = 0; i < store.chunkCount; i++) {
      switch ((store.has(i), start)) {
        case (true, null):
          start = i;
        case (false, final s?):
          runs.add((fraction(s), fraction(i)));
          start = null;
        default:
          break;
      }
    }
    if (start case final s?) runs.add((fraction(s), 1));

    _savedRuns[key] = (now, runs);
    return runs;
  }

  /// Returns the local URL to play [url] through.
  Future<String> register(String url, Map<String, String>? headers) async {
    final server = await _start();
    final key = cacheManager.generateCacheKey(url);

    if (!_sources.containsKey(key)) {
      _sources[key] = await _describe(key, url, headers ?? const {});
    }

    final name = Uri.parse(url).pathSegments.lastOrNull ?? 'video';
    return 'http://127.0.0.1:${server.port}/$key/${Uri.encodeComponent(name)}';
  }

  Future<_ProxySource> _describe(
    String key,
    String url,
    Map<String, String> headers,
  ) async {
    final dir = (await cacheManager.getCacheDirectory()).path;
    final metaFile = File(p.join(dir, '$key.meta'));

    var (size, contentType) = _readMeta(metaFile);
    if (size == null || contentType == null) {
      (size, contentType) = await _head(url, headers);
      await metaFile.writeAsString(
        jsonEncode({'size': size, 'type': contentType}),
      );
    }

    // Pieces are kept for any video up to half the cache, not only under the
    // per-file limit, so long videos keep what was loaded across seeks.
    final limit = cacheManager.maxTotalCacheSize;
    final persist = limit == -1 || size <= limit ~/ 2;

    return _ProxySource(
      url: url,
      headers: headers,
      size: size,
      contentType: contentType,
      store: persist
          ? VideoChunkStore(directory: dir, key: key, totalSize: size)
          : null,
    );
  }

  (int?, String?) _readMeta(File file) {
    try {
      final json = jsonDecode(file.readAsStringSync());
      return switch (json) {
        {'size': final int size, 'type': final String type} => (size, type),
        _ => (null, null),
      };
    } on Exception {
      return (null, null);
    }
  }

  Future<(int, String)> _head(String url, Map<String, String> headers) async {
    final request = await _client.headUrl(Uri.parse(url));
    headers.forEach(request.headers.set);
    final response = await request.close();
    await response.drain<void>();

    final size = response.contentLength;
    final ranges = response.headers.value(HttpHeaders.acceptRangesHeader);
    if (response.statusCode != 200 || size <= 0 || ranges != 'bytes') {
      throw HttpException(
        'No ranged access (status ${response.statusCode}, size $size, accept-ranges $ranges)',
      );
    }

    final type = response.headers.contentType?.mimeType ?? 'video/mp4';
    return (size, type);
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    var started = false;

    try {
      final segments = request.uri.pathSegments;
      final source = segments.isEmpty ? null : _sources[segments.first];
      if (source == null) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }

      final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
      final range = parseRangeHeader(rangeHeader, source.size);
      if (range == null) {
        response
          ..statusCode = HttpStatus.requestedRangeNotSatisfiable
          ..headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes */${source.size}',
          );
        await response.close();
        return;
      }

      response
        ..statusCode = rangeHeader == null
            ? HttpStatus.ok
            : HttpStatus.partialContent
        ..contentLength = range.end - range.start + 1
        ..headers.set(HttpHeaders.contentTypeHeader, source.contentType)
        ..headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      if (rangeHeader != null) {
        response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes ${range.start}-${range.end}/${source.size}',
        );
      }

      if (request.method == 'HEAD') {
        await response.close();
        return;
      }

      started = true;
      switch (source.store) {
        case final store?:
          await _serveStored(source, store, range, response);
        case null:
          await _pipe(source, range, response);
      }
      await response.close();
    } catch (e) {
      // A seek or a closed player drops the connection mid-response; that
      // is the normal way a read ends, not a failure.
      final dropped = e is SocketException || e is HttpException;
      if (started && dropped) {
        logger?.debug(_kTag, 'Read ended: $e');
      } else {
        logger?.warn(_kTag, 'Request failed: $e');
      }
      try {
        if (!started) response.statusCode = HttpStatus.badGateway;
        await response.close();
      } on Object {
        // Socket already gone.
      }
    }
  }

  Future<void> _serveStored(
    _ProxySource source,
    VideoChunkStore store,
    ByteRange range,
    HttpResponse response,
  ) async {
    var pos = range.start;
    final lastChunk = store.chunkOf(range.end);

    while (pos <= range.end) {
      final index = store.chunkOf(pos);

      if (store.read(index) case final bytes?) {
        final begin = store.chunkStart(index);
        final to = math.min(range.end, store.chunkEnd(index)) + 1;
        response.add(Uint8List.sublistView(bytes, pos - begin, to - begin));
        await response.flush();
        pos = to;
        continue;
      }

      final runEnd = store.missingRunEnd(index, lastChunk);
      pos = await _fetchRun(
        source,
        store,
        index,
        runEnd,
        pos,
        range.end,
        response,
      );
    }
  }

  /// Fetches pieces [first]..[last] in one request, saving each as it
  /// completes and forwarding bytes from [from] to [end] to the player.
  ///
  /// The request starts at [from] rather than at the start of its piece, so
  /// after a seek the player waits only for the bytes it asked for. That
  /// first piece is then incomplete and isn't saved; it is fetched again
  /// when the player reads it.
  Future<int> _fetchRun(
    _ProxySource source,
    VideoChunkStore store,
    int first,
    int last,
    int from,
    int end,
    HttpResponse response,
  ) async {
    final to = store.chunkEnd(last);
    await cacheManager.reserveSpace(to - from + 1);

    final origin = await _openRange(source, from, to);
    final buffer = BytesBuilder(copy: false);
    var chunk = from > store.chunkStart(first) ? first + 1 : first;
    var offset = from;
    var pos = from;

    await for (final data in origin) {
      final bytes = data is Uint8List ? data : Uint8List.fromList(data);
      final dataEnd = offset + bytes.length;

      // Save first, so a piece is on disk before the player can ask again.
      var i = math.max(
        0,
        math.min(bytes.length, store.chunkStart(chunk) - offset),
      );
      while (i < bytes.length && chunk <= last) {
        final take = math.min(
          store.chunkLength(chunk) - buffer.length,
          bytes.length - i,
        );
        buffer.add(Uint8List.sublistView(bytes, i, i + take));
        i += take;
        if (buffer.length == store.chunkLength(chunk)) {
          await store.write(chunk, buffer.takeBytes());
          chunk++;
        }
      }

      final sendFrom = math.max(pos, offset);
      final sendTo = math.min(end + 1, dataEnd);
      if (sendTo > sendFrom) {
        response.add(
          Uint8List.sublistView(bytes, sendFrom - offset, sendTo - offset),
        );
        pos = sendTo;
      }
      offset = dataEnd;

      await response.flush();
    }

    if (offset <= to) {
      throw HttpException('Site closed the connection at byte $offset of $to');
    }

    unawaited(_joinIfComplete(store));
    return pos;
  }

  Future<void> _pipe(
    _ProxySource source,
    ByteRange range,
    HttpResponse response,
  ) async {
    final origin = await _openRange(source, range.start, range.end);
    await response.addStream(origin);
  }

  Future<HttpClientResponse> _openRange(
    _ProxySource source,
    int from,
    int to,
  ) async {
    final request = await _client.getUrl(Uri.parse(source.url));
    source.headers.forEach(request.headers.set);
    request.headers.set(HttpHeaders.rangeHeader, 'bytes=$from-$to');
    final response = await request.close();

    if (response.statusCode != HttpStatus.partialContent) {
      await response.drain<void>();
      throw HttpException(
        'Site answered ${response.statusCode} to a range request',
      );
    }
    return response;
  }

  Future<void> _joinIfComplete(VideoChunkStore store) async {
    if (_joining.contains(store.key) || !store.isComplete) return;
    _joining.add(store.key);
    try {
      if (await store.assemble()) {
        logger?.info(_kTag, 'Saved the whole video to the cache');
      }
    } on FileSystemException catch (e) {
      logger?.warn(_kTag, 'Could not join video pieces: $e');
    } finally {
      _joining.remove(store.key);
    }
  }

  Future<void> close() async {
    _client.close(force: true);
    final server = await _server;
    await server?.close(force: true);
    _server = null;
  }
}
