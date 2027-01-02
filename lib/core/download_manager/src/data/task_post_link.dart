// Package imports:
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../../configs/config/types.dart';
import '../../../configs/manage/providers.dart';
import '../../../downloads/background/types.dart';
import '../../../downloads/downloader/types.dart' show DownloaderMetadata;
import '../../../posts/post/providers.dart';
import '../../../posts/post/types.dart' show PostIdOnly;

/// The page of the post a download came from, or null when the task doesn't
/// say which post or site that was.
String? taskPostLink(WidgetRef ref, Task task) {
  final meta = DownloaderMetadata.fromJsonString(task.metaData);
  return switch ((meta.siteUrl, meta.postId)) {
    (final site?, final id?) => postPageLink(ref, siteUrl: site, postId: id),
    _ => null,
  };
}

/// A post's page on [siteUrl], made with a profile for that site (the
/// current one when it matches).
String? postPageLink(
  WidgetRef ref, {
  required String siteUrl,
  required int postId,
}) {
  final current = ref.readConfig;
  final config = switch (siteUrl) {
    final url when url != current.url =>
      ref.read(booruConfigProvider).firstWhereOrNull((c) => c.url == url),
    _ => current,
  };
  return switch (config) {
    final c? => switch (ref
        .read(postLinkGeneratorProvider(c.auth))
        .getLink(PostIdOnly(postId))) {
      '' => null,
      final link => link,
    },
    null => null,
  };
}
