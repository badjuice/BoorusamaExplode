// Dart imports:
import 'dart:io';

// Package imports:
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../configs/config/types.dart';
import '../../../../downloads/history/providers.dart';
import '../../../../http/client/providers.dart';
import '../../../post/types.dart';

typedef PostFileSizeKey = ({BooruConfigAuth config, Post post, bool askServer});

/// The size of a post's file when the site doesn't list it: read from the
/// phone when the post was downloaded. Only with askServer is the server
/// asked, through a HEAD request that sends no file data, so opening posts
/// costs no extra requests.
final postFileSizeProvider = FutureProvider.autoDispose
    .family<int?, PostFileSizeKey>((ref, key) async {
      final (:config, :post, :askServer) = key;
      if (post.fileSize > 0) return post.fileSize;

      final path = await ref.watch(
        downloadedFilePathProvider((siteUrl: config.url, postId: post.id))
            .future,
      );
      if (path case final path?) {
        try {
          return await File(path).length();
        } on FileSystemException {
          // Fall through to the server.
        }
      }

      final url = post.originalImageUrl;
      if (!askServer || url.isEmpty) return null;
      try {
        final response = await ref
            .read(defaultDioProvider(config))
            .head<void>(
              url,
              options: Options(
                receiveTimeout: const Duration(seconds: 10),
                followRedirects: true,
              ),
            );
        return switch (int.tryParse(
          response.headers.value(Headers.contentLengthHeader) ?? '',
        )) {
          final size? when size > 0 => size,
          _ => null,
        };
      } on DioException {
        return null;
      }
    });
