// Project imports:
import '../../../downloads/background/types.dart';
import '../../../downloads/downloader/types.dart';
import '../../../posts/post/types.dart';
import '../../../posts/post/src/data/post_link_generator_impl.dart';
import '../types/download_filter.dart';

typedef PostLinkResolver = String? Function(String siteUrl, int postId);

/// Builds a post page link from the generator's url pattern, without a post.
String? postLinkFromGenerator(PostLinkGenerator generator, int postId) {
  String trim(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  return switch (generator) {
    PluralPostLinkGenerator(:final baseUrl) => '${trim(baseUrl)}/posts/$postId',
    SingularPostLinkGenerator(:final baseUrl) =>
      '${trim(baseUrl)}/post/$postId',
    IndexPhpPostLinkGenerator(:final baseUrl) =>
      '${trim(baseUrl)}/index.php?page=post&s=view&id=$postId',
    _ => null,
  };
}

/// The post page when the task knows its site and post, else the file url.
String taskLink(Task task, PostLinkResolver postLink) {
  final meta = DownloaderMetadata.fromJsonString(task.metaData);

  return switch ((meta.siteUrl, meta.postId)) {
    (final site?, final id?) => postLink(site, id) ?? task.url,
    _ => task.url,
  };
}

/// One link per line, under a `# <tab> (<count>)` header per tab.
String formatTaskLinks(
  List<(DownloadFilter, String, List<TaskUpdate>)> sections,
  PostLinkResolver postLink,
) {
  final buffer = StringBuffer();

  for (final (_, label, updates) in sections) {
    if (updates.isEmpty) continue;
    final links = <String, String?>{};
    for (final u in updates) {
      links.putIfAbsent(taskLink(u.task, postLink), () => failureReason(u));
    }
    buffer
      ..writeln('# $label (${links.length})')
      ..writeAll(
        links.entries.map(
          (e) => e.value == null ? e.key : '${e.key}  # ${e.value}',
        ),
        '\n',
      )
      ..writeln()
      ..writeln();
  }

  return buffer.toString().trimRight();
}

/// One line on why a failed task failed, or null when it has no error.
String? failureReason(TaskUpdate update) {
  final e = switch (update) {
    TaskStatusUpdate(:final exception?) => exception,
    _ => null,
  };
  if (e == null) return null;

  final detail = e.description.contains('<')
      ? ''
      : e.description.trim().split('\n').first;
  final short = detail.length > 100 ? '${detail.substring(0, 100)}...' : detail;
  final code = switch (e) {
    final TaskHttpException h when h.httpResponseCode > 0 =>
      ' HTTP ${h.httpResponseCode}',
    _ => '',
  };

  return [e.exceptionType + code, if (short.isNotEmpty) short].join(': ');
}
