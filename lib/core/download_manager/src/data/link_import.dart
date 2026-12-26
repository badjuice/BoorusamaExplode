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

    seen.add((host: uri.host.toLowerCase(), postId: id));
  }

  return seen.toList();
}
