// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../../../downloads/history/types.dart';
import '../../../stats/types.dart';

/// A saved post with what its file looks like now: its size is null when
/// the file is gone.
typedef DownloadedItem = ({DownloadedPost post, int? size});

enum DownloadedSort { newest, oldest, largest, smallest }

enum DownloadedKind { all, image, gif, video, missing }

class DownloadedQuery extends Equatable {
  const DownloadedQuery({
    this.text = '',
    this.site,
    this.kind = DownloadedKind.all,
    this.sort = DownloadedSort.newest,
  });

  final String text;
  final String? site;
  final DownloadedKind kind;
  final DownloadedSort sort;

  bool get isFiltered =>
      text.trim().isNotEmpty || site != null || kind != DownloadedKind.all;

  DownloadedQuery copyWith({
    String? text,
    String? Function()? site,
    DownloadedKind? kind,
    DownloadedSort? sort,
  }) => DownloadedQuery(
    text: text ?? this.text,
    site: site != null ? site() : this.site,
    kind: kind ?? this.kind,
    sort: sort ?? this.sort,
  );

  /// Words that must all match. A number matches the post id, anything else
  /// a tag or the site.
  List<String> get _terms => [
    for (final t in text.toLowerCase().split(RegExp(r'\s+')))
      if (t.replaceFirst('#', '') case final term when term.isNotEmpty) term,
  ];

  bool matchesText(DownloadedItem item) {
    final terms = _terms;
    if (terms.isEmpty) return true;
    final post = item.post;
    final tags = post.tags?.toLowerCase().split(' ') ?? const <String>[];
    final site = downloadedSiteOf(post.siteUrl);
    return terms.every(
      (term) => switch (int.tryParse(term)) {
        final _? when '${post.postId}'.startsWith(term) => true,
        _ =>
          site.contains(term) ||
              tags.any((tag) => tag.contains(term.replaceAll(' ', '_'))),
      },
    );
  }

  bool matchesKind(DownloadedItem item, DownloadedKind kind) => switch (kind) {
    DownloadedKind.all => true,
    DownloadedKind.missing => item.size == null,
    DownloadedKind.image => kindOf(item) == MediaKind.image,
    DownloadedKind.gif => kindOf(item) == MediaKind.gif,
    DownloadedKind.video => kindOf(item) == MediaKind.video,
  };

  /// What the filters other than [kind] let through, for the kind counts.
  List<DownloadedItem> beforeKind(List<DownloadedItem> items) => [
    for (final i in items)
      if ((site == null || downloadedSiteOf(i.post.siteUrl) == site) &&
          matchesText(i))
        i,
  ];

  List<DownloadedItem> apply(List<DownloadedItem> items) {
    final shown = [
      for (final i in beforeKind(items))
        if (matchesKind(i, kind)) i,
    ];
    int bySize(DownloadedItem a, DownloadedItem b) =>
        (a.size ?? -1).compareTo(b.size ?? -1);
    int byDate(DownloadedItem a, DownloadedItem b) =>
        a.post.downloadedAt.compareTo(b.post.downloadedAt);
    return shown..sort(
      switch (sort) {
        DownloadedSort.newest => (a, b) => byDate(b, a),
        DownloadedSort.oldest => byDate,
        DownloadedSort.largest => (a, b) => bySize(b, a),
        DownloadedSort.smallest => bySize,
      },
    );
  }

  @override
  List<Object?> get props => [text, site, kind, sort];
}

MediaKind kindOf(DownloadedItem item) => mediaKindOf(item.post);

String downloadedSiteOf(String siteUrl) => siteNameOf(siteUrl);

/// Where a date falls, for section headers: today, yesterday, the last
/// seven days, then by month.
sealed class DownloadedSection extends Equatable {
  const DownloadedSection();

  factory DownloadedSection.of(DateTime time, DateTime now) {
    final day = DateTime(time.year, time.month, time.day);
    final today = DateTime(now.year, now.month, now.day);
    return switch (today.difference(day).inDays) {
      <= 0 => const SectionToday(),
      1 => const SectionYesterday(),
      < 7 => const SectionThisWeek(),
      _ => SectionMonth(time.year, time.month),
    };
  }

  @override
  List<Object?> get props => [];
}

final class SectionToday extends DownloadedSection {
  const SectionToday();
}

final class SectionYesterday extends DownloadedSection {
  const SectionYesterday();
}

final class SectionThisWeek extends DownloadedSection {
  const SectionThisWeek();
}

final class SectionMonth extends DownloadedSection {
  const SectionMonth(this.year, this.month);

  final int year;
  final int month;

  @override
  List<Object?> get props => [year, month];
}

/// Splits items already sorted by date into runs that share a section.
List<(DownloadedSection, List<DownloadedItem>)> sectionsOf(
  List<DownloadedItem> items,
  DateTime now,
) {
  final sections = <(DownloadedSection, List<DownloadedItem>)>[];
  for (final item in items) {
    final section = DownloadedSection.of(item.post.downloadedAt, now);
    if (sections.lastOrNull case (final last, final list)
        when last == section) {
      list.add(item);
    } else {
      sections.add((section, [item]));
    }
  }
  return sections;
}
