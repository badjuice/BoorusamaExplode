typedef ImportedPostLink = ({String host, int postId});

final _separators = RegExp(r'[\s,]+');
final _pathId = RegExp(r'/(?:posts?|view|show)/(\d+)');

/// Post links from text separated by commas, spaces or new lines, in order
/// and without repeats. Tokens that aren't http links to a post are skipped.
List<ImportedPostLink> parsePostLinks(String text) {
  final seen = <ImportedPostLink>{};

  for (final token in text.split(_separators)) {
    final uri = Uri.tryParse(token);
    if (uri == null || !uri.hasScheme || !uri.scheme.startsWith('http')) {
      continue;
    }
    if (uri.host.isEmpty) continue;

    final id = switch (uri.queryParameters['id']) {
      final q? => int.tryParse(q),
      null => switch (_pathId.firstMatch(uri.path)?.group(1)) {
        final p? => int.tryParse(p),
        null => null,
      },
    };
    if (id == null) continue;

    seen.add((host: normalizeLinkHost(uri.host), postId: id));
  }

  return seen.toList();
}

/// `www.site.com` and `site.com` are the same site.
String normalizeLinkHost(String host) =>
    host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');

/// The host of a site url, normalized like imported links.
String? linkHostOf(String? url) => switch (Uri.tryParse(url ?? '')?.host) {
  final host? when host.isNotEmpty => normalizeLinkHost(host),
  _ => null,
};

/// Links whose post isn't already downloaded, waiting or in the download
/// list, given the posts known on each host.
List<ImportedPostLink> unknownLinks(
  List<ImportedPostLink> links,
  Set<ImportedPostLink> known,
) => [
  for (final link in links)
    if (!known.contains(link)) link,
];
