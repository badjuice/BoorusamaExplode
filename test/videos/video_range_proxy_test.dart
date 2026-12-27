// Dart imports:
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

// Package imports:
import 'package:background_downloader/background_downloader.dart';
import 'package:cache_manager/cache_manager.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

// Project imports:
import 'package:boorusama/core/videos/cache/src/video_chunk_store.dart';
import 'package:boorusama/core/videos/cache/src/video_range_proxy.dart';

void main() {
  group('range header', () {
    final cases = [
      (header: null, expected: (start: 0, end: 99)),
      (header: 'bytes=0-', expected: (start: 0, end: 99)),
      (header: 'bytes=10-19', expected: (start: 10, end: 19)),
      (header: 'bytes=90-500', expected: (start: 90, end: 99)),
      (header: 'bytes=-10', expected: (start: 90, end: 99)),
      (header: 'bytes=100-', expected: null),
      (header: 'bytes=20-10', expected: null),
      (header: 'items=0-1', expected: null),
    ];
    for (final c in cases) {
      test('${c.header} on 100 bytes gives ${c.expected}', () {
        expect(parseRangeHeader(c.header, 100), c.expected);
      });
    }
  });

  group('proxy', () {
    late HttpServer origin;
    late Directory dir;
    late VideoRangeProxy proxy;
    late Uint8List video;
    final requested = <String?>[];

    setUp(() async {
      final random = math.Random(1);
      video = Uint8List.fromList(
        List.generate(2 * kVideoChunkSize + 300000, (_) => random.nextInt(256)),
      );
      requested.clear();

      origin = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      origin.listen((request) async {
        final res = request.response
          ..headers.set(HttpHeaders.acceptRangesHeader, 'bytes')
          ..headers.contentType = ContentType('video', 'mp4');
        if (request.method == 'HEAD') {
          res.contentLength = video.length;
          await res.close();
          return;
        }
        final header = request.headers.value(HttpHeaders.rangeHeader);
        requested.add(header);
        final range = parseRangeHeader(header, video.length)!;
        res
          ..statusCode = HttpStatus.partialContent
          ..contentLength = range.end - range.start + 1
          ..headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes ${range.start}-${range.end}/${video.length}',
          )
          ..add(Uint8List.sublistView(video, range.start, range.end + 1));
        await res.close();
      });

      dir = await Directory.systemTemp.createTemp('proxy_test');
      proxy = VideoRangeProxy(
        cacheManager: VideoCacheManager(
          fileDownloader: FileDownloader(),
          dio: Dio(),
          cacheRootPathProvider: () => dir.path,
        ),
      );
    });

    tearDown(() async {
      await proxy.close();
      await origin.close(force: true);
      await dir.delete(recursive: true);
    });

    Future<Uint8List> read(String url, String? range) async {
      final client = HttpClient();
      try {
        final request = await client.getUrl(Uri.parse(url));
        if (range != null) request.headers.set(HttpHeaders.rangeHeader, range);
        final response = await request.close();
        final builder = BytesBuilder();
        await response.forEach(builder.add);
        return builder.takeBytes();
      } finally {
        client.close();
      }
    }

    test('serves ranges and fetches only the pieces it lacks', () async {
      final url = await proxy.register(
        'http://127.0.0.1:${origin.port}/v/clip.mp4',
        {},
      );

      final tail = await read(url, 'bytes=${kVideoChunkSize + 10}-');
      expect(tail, Uint8List.sublistView(video, kVideoChunkSize + 10));
      // A seek asks the site for its own byte, not the start of its piece.
      expect(requested, ['bytes=${kVideoChunkSize + 10}-${video.length - 1}']);

      final whole = await read(url, null);
      expect(whole, video);
      // The piece the seek landed in wasn't complete, so it is fetched with
      // the first one; the last piece stayed saved.
      expect(requested.last, 'bytes=0-${2 * kVideoChunkSize - 1}');
      expect(requested, hasLength(2));

      await Future<void>.delayed(const Duration(milliseconds: 200));
      final again = await read(url, 'bytes=5-');
      expect(again, Uint8List.sublistView(video, 5));
      expect(requested, hasLength(2));

      final cacheDir = Directory(p.join(dir.path, 'cachevideo'));
      final names = cacheDir.listSync().map((f) => p.basename(f.path));
      expect(names.where((n) => n.contains('.part')), isEmpty);
    });
  });
}
