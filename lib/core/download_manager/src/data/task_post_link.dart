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
  final current = ref.readConfig;
  final config = switch (meta.siteUrl) {
    final url? when url != current.url =>
      ref.read(booruConfigProvider).firstWhereOrNull((c) => c.url == url),
    _ => current,
  };
  return switch ((meta.postId, config)) {
    (final id?, final c?) => switch (ref
        .read(postLinkGeneratorProvider(c.auth))
        .getLink(PostIdOnly(id))) {
      '' => null,
      final link => link,
    },
    _ => null,
  };
}
