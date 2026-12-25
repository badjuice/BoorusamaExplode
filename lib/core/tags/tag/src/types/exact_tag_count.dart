/// Exact post counts for sites whose own tag counter drifts.
///
/// Realbooru's sidebar counts are stored per tag and not kept up to date:
/// "tagme" shows about twice the posts a search finds, newer tags show too
/// few. The search pages are always right, so the count is read from them.
library;

/// Sites that get a "Count exactly" action and an approximate marker.
bool hasUnreliableTagCounts(String siteUrl) =>
    Uri.tryParse(siteUrl)?.host.endsWith('realbooru.com') ?? false;

/// The offset of the last result page, or 0 when there is only one.
int lastPageOffset(String html) {
  final offsets = RegExp(r'[?&;]pid=(\d+)')
      .allMatches(html)
      .map((m) => int.tryParse(m.group(1) ?? '') ?? 0);
  return offsets.fold(0, (a, b) => b > a ? b : a);
}

/// Thumbnails on one result page.
int thumbnailCount(String html) =>
    RegExp(r'<a[^>]+id="p\d+"').allMatches(html).length;

/// Counts the posts of a search with at most two page loads: the first page
/// links to the last one, and the last one holds the remainder.
Future<int?> countSearchResults(
  Future<String?> Function(int offset) fetchPage,
) async {
  final first = await fetchPage(0);
  if (first == null) return null;

  final last = lastPageOffset(first);
  if (last == 0) return thumbnailCount(first);

  final lastPage = await fetchPage(last);
  if (lastPage == null) return null;
  return last + thumbnailCount(lastPage);
}
