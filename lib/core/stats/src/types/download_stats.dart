// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../../../downloads/history/types.dart';

enum MediaKind { image, gif, video }

const _videoExtensions = {'mp4', 'webm', 'mkv', 'mov', 'm4v', 'avi'};

MediaKind mediaKindOf(DownloadedPost post) {
  final path = post.filePath ?? '';
  final dot = path.lastIndexOf('.');
  final ext = dot < 0 ? '' : path.substring(dot + 1).toLowerCase();

  return switch (ext) {
    'gif' => MediaKind.gif,
    final e when _videoExtensions.contains(e) => MediaKind.video,
    '' when post.isVideo => MediaKind.video,
    _ => MediaKind.image,
  };
}

/// The site's host without "www.", e.g. "realbooru.com".
String siteNameOf(String siteUrl) => switch (Uri.tryParse(siteUrl)?.host) {
  final host? when host.isNotEmpty => host.replaceFirst(RegExp(r'^www\.'), ''),
  _ => siteUrl,
};

/// A month as `yyyy-mm`, the key the stats are grouped by.
String monthKey(DateTime time) =>
    '${time.year}-${time.month.toString().padLeft(2, '0')}';

/// The [count] months up to and including [now]'s, oldest first.
List<String> lastMonths(DateTime now, int count) => [
  for (var i = count - 1; i >= 0; i--)
    monthKey(DateTime(now.year, now.month - i)),
];

class DownloadStats extends Equatable {
  const DownloadStats({
    required this.total,
    required this.totalBytes,
    required this.byKind,
    required this.bytesByKind,
    required this.bySite,
    required this.byMonth,
    this.since,
  });

  /// Groups [posts]; [sizeOf] gives a post's file size, null when the file
  /// is gone.
  factory DownloadStats.from(
    Iterable<DownloadedPost> posts, {
    required int? Function(DownloadedPost post) sizeOf,
  }) {
    final byKind = <MediaKind, int>{};
    final bytesByKind = <MediaKind, int>{};
    final bySite = <String, int>{};
    final byMonth = <String, int>{};
    var total = 0;
    var totalBytes = 0;
    DateTime? since;

    for (final post in posts) {
      final kind = mediaKindOf(post);
      if (since == null || post.downloadedAt.isBefore(since)) {
        since = post.downloadedAt;
      }
      final size = sizeOf(post) ?? 0;
      total++;
      totalBytes += size;
      byKind.update(kind, (n) => n + 1, ifAbsent: () => 1);
      bytesByKind.update(kind, (n) => n + size, ifAbsent: () => size);
      bySite.update(siteNameOf(post.siteUrl), (n) => n + 1, ifAbsent: () => 1);
      byMonth.update(
        monthKey(post.downloadedAt),
        (n) => n + 1,
        ifAbsent: () => 1,
      );
    }

    return DownloadStats(
      total: total,
      totalBytes: totalBytes,
      byKind: byKind,
      bytesByKind: bytesByKind,
      bySite: bySite,
      byMonth: byMonth,
      since: since,
    );
  }

  final int total;
  final int totalBytes;
  final Map<MediaKind, int> byKind;
  final Map<MediaKind, int> bytesByKind;
  final Map<String, int> bySite;
  final Map<String, int> byMonth;

  /// When the oldest download in the history finished.
  final DateTime? since;

  /// Sites by download count, most first.
  List<MapEntry<String, int>> get sitesRanked =>
      bySite.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

  @override
  List<Object?> get props => [
    total,
    totalBytes,
    byKind,
    bytesByKind,
    bySite,
    byMonth,
    since,
  ];
}
