// Dart imports:
import 'dart:io';
import 'dart:isolate';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:foundation/foundation.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sliver_masonry_grid/sliver_masonry_grid.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../../configs/config/types.dart';
import '../../../configs/manage/providers.dart';
import '../../../downloads/history/providers.dart';
import '../../../downloads/history/types.dart';
import '../../../images/booru_image.dart';
import '../../../../foundation/clipboard.dart';
import '../../../../foundation/filesystem.dart';
import '../../../../foundation/url_launcher.dart';
import '../../../cache/providers.dart';
import '../../../posts/post/widgets.dart' show MediaTypeColors;
import '../../../settings/providers.dart';
import '../../../stats/types.dart' show MediaKind;
import '../data/task_post_link.dart';
import '../providers/tag_backfill.dart';
import '../types/downloaded_query.dart';
import 'downloaded_file_viewer.dart';

/// Every post the app has saved, newest first, across all sites.
final downloadedPostsProvider =
    FutureProvider.autoDispose<List<DownloadedPost>>((ref) async {
      // Refresh whenever something is downloaded or forgotten, and as
      // rebuilt tags are saved.
      ref
        ..watch(downloadHistoryProvider)
        ..watch(tagBackfillProvider.select((s) => s.saved));
      final repo = await ref.watch(downloadedPostRepoProvider.future);
      return repo.getAll();
    });

enum DownloadedLayout { grid, masonry, list }

DownloadedLayout _layoutFrom(String name) => DownloadedLayout.values.firstWhere(
  (l) => l.name == name,
  orElse: () => DownloadedLayout.grid,
);

void openDownloadedPage(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const DownloadedPage()),
  );
}

String _host(String url) => Uri.tryParse(url)?.host ?? url;

/// Saved posts with the size of their file, or null when it is gone. File
/// sizes are read in a background isolate.
final downloadedItemsProvider =
    FutureProvider.autoDispose<List<DownloadedItem>>((ref) async {
      final posts = await ref.watch(downloadedPostsProvider.future);
      final paths = [for (final p in posts) p.filePath ?? ''];
      final sizes = await Isolate.run(
        () => [for (final p in paths) _sizeOf(p)],
      );
      return [
        for (final (i, post) in posts.indexed) (post: post, size: sizes[i]),
      ];
    });

int? _sizeOf(String path) {
  if (path.isEmpty) return null;
  try {
    final stat = FileStat.statSync(path);
    return stat.type == FileSystemEntityType.file ? stat.size : null;
  } on FileSystemException {
    return null;
  }
}

const _kSortKey = 'downloaded_sort';

class DownloadedPage extends ConsumerStatefulWidget {
  const DownloadedPage({super.key});

  @override
  ConsumerState<DownloadedPage> createState() => _DownloadedPageState();
}

class _DownloadedPageState extends ConsumerState<DownloadedPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  var _query = const DownloadedQuery();
  var _searching = false;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(miscDataProvider(_kSortKey));
    _query = _query.copyWith(
      sort: DownloadedSort.values.firstWhere(
        (s) => s.name == saved,
        orElse: () => DownloadedSort.newest,
      ),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _setQuery(DownloadedQuery query) {
    setState(() => _query = query);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _clearFilters() {
    _search.clear();
    _setQuery(DownloadedQuery(sort: _query.sort));
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.t.download.gallery;
    final items = ref.watch(downloadedItemsProvider);
    final layout = _layoutFrom(
      ref.watch(settingsProvider.select((s) => s.downloadedLayout)),
    );

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: strings.search_hint,
                  border: InputBorder.none,
                ),
                onChanged: (text) => _setQuery(_query.copyWith(text: text)),
              )
            : Text(strings.title),
        actions: [
          IconButton(
            tooltip: strings.search,
            icon: Icon(_searching ? Symbols.close : Symbols.search),
            onPressed: () {
              if (_searching) {
                _search.clear();
                _setQuery(_query.copyWith(text: ''));
              }
              setState(() => _searching = !_searching);
            },
          ),
          const _TagBackfillButton(),
          PopupMenuButton<DownloadedSort>(
            tooltip: strings.sort,
            icon: const Icon(Symbols.sort),
            initialValue: _query.sort,
            onSelected: (sort) {
              _setQuery(_query.copyWith(sort: sort));
              ref.read(miscDataProvider(_kSortKey).notifier).put(sort.name);
            },
            itemBuilder: (context) => [
              for (final sort in DownloadedSort.values)
                PopupMenuItem(
                  value: sort,
                  child: Row(
                    spacing: 12,
                    children: [
                      Icon(_sortIcon(sort)),
                      Text(_sortLabel(context, sort)),
                    ],
                  ),
                ),
            ],
          ),
          PopupMenuButton<DownloadedLayout>(
            tooltip: strings.layout,
            icon: Icon(_layoutIcon(layout)),
            initialValue: layout,
            onSelected: (value) {
              final settings = ref.read(settingsProvider);
              ref
                  .read(settingsNotifierProvider.notifier)
                  .updateSettings(
                    settings.copyWith(downloadedLayout: value.name),
                  );
            },
            itemBuilder: (context) => [
              for (final l in DownloadedLayout.values)
                PopupMenuItem(
                  value: l,
                  child: Row(
                    spacing: 12,
                    children: [
                      Icon(_layoutIcon(l)),
                      Text(switch (l) {
                        DownloadedLayout.grid => strings.layout_grid,
                        DownloadedLayout.masonry => strings.layout_masonry,
                        DownloadedLayout.list => strings.layout_list,
                      }),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      body: switch (items) {
        AsyncData(:final value) when value.isEmpty => Center(
          child: Text(strings.empty),
        ),
        AsyncData(:final value) => _buildBody(value, layout),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const Column(
          children: [LinearProgressIndicator(), Spacer()],
        ),
      },
    );
  }

  Widget _buildBody(List<DownloadedItem> items, DownloadedLayout layout) {
    final strings = context.t.download.gallery;
    final sites = <String, int>{};
    for (final i in items) {
      sites.update(
        downloadedSiteOf(i.post.siteUrl),
        (n) => n + 1,
        ifAbsent: () => 1,
      );
    }
    final siteNames = sites.keys.toList()
      ..sort((a, b) => sites[b]!.compareTo(sites[a]!));
    final query = switch (_query.site) {
      final s? when !sites.containsKey(s) => _query.copyWith(site: () => null),
      _ => _query,
    };
    final beforeKind = query.beforeKind(items);
    final shown = query.apply(items);
    final byDate =
        query.sort == DownloadedSort.newest ||
        query.sort == DownloadedSort.oldest;
    final sections = byDate
        ? sectionsOf(shown, DateTime.now())
        : [(null, shown)];

    void open(DownloadedItem item) => openDownloadedFiles(
      context,
      [
        for (final i in shown)
          DownloadedFile(
            i.post.filePath ?? '',
            siteUrl: i.post.siteUrl,
            postId: i.post.postId,
            downloadedAt: i.post.downloadedAt,
          ),
      ],
      shown.indexOf(item),
    );

    Widget tile(DownloadedItem item) => _DownloadedTile(
      item: item,
      layout: layout,
      onTap: () => open(item),
      onLongPress: () => _showOptions(item, () => open(item)),
    );

    Widget grid(List<DownloadedItem> list) => SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      sliver: switch (layout) {
        DownloadedLayout.grid => SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 160,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: list.length,
          itemBuilder: (_, i) => tile(list[i]),
        ),
        DownloadedLayout.masonry => SliverMasonryGrid.extent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          childCount: list.length,
          itemBuilder: (_, i) => tile(list[i]),
        ),
        DownloadedLayout.list => SliverList.builder(
          itemCount: list.length,
          itemBuilder: (_, i) => tile(list[i]),
        ),
      },
    );

    return Scrollbar(
      controller: _scroll,
      interactive: true,
      thickness: 8,
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverToBoxAdapter(
            child: _FilterBar(
              kindCounts: {
                for (final k in DownloadedKind.values)
                  k: beforeKind.where((i) => query.matchesKind(i, k)).length,
              },
              kind: query.kind,
              onKind: (k) => _setQuery(query.copyWith(kind: k)),
              sites: [for (final s in siteNames) (name: s, count: sites[s]!)],
              site: query.site,
              onSite: (s) => _setQuery(query.copyWith(site: () => s)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.showing(
                        shown: _numbers.format(shown.length),
                        total: _numbers.format(items.length),
                      ),
                      style: TextStyle(
                        color: Kurumi.themeOf(context).colorScheme.hintColor,
                      ),
                    ),
                  ),
                  // Kept in place while disabled, so the row doesn't move.
                  TextButton(
                    onPressed: query.isFiltered ? _clearFilters : null,
                    child: Text(strings.clear_filters),
                  ),
                ],
              ),
            ),
          ),
          if (_searching && items.any((i) => i.post.tags == null))
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Text(
                  strings.tags_note,
                  style: TextStyle(
                    color: Kurumi.themeOf(context).colorScheme.hintColor,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          if (shown.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Center(child: Text(strings.no_match)),
              ),
            ),
          for (final (section, list) in sections) ...[
            if (section != null)
              SliverToBoxAdapter(
                child: _SectionHeader(section: section, count: list.length),
              ),
            grid(list),
          ],
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 24),
          ),
        ],
      ),
    );
  }

  Future<void> _showOptions(DownloadedItem item, VoidCallback open) {
    final strings = context.t.download.gallery;
    final post = item.post;
    final path = post.filePath;
    final link = postPageLink(ref, siteUrl: post.siteUrl, postId: post.postId);
    final launcher = ref.read(externalUrlLauncherProvider);
    final scheme = Kurumi.themeOf(context).colorScheme;

    return Kurumi.showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        final navigator = Navigator.of(sheetContext);
        Widget option(
          IconData icon,
          String title,
          VoidCallback onTap, {
          Color? color,
        }) => ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          leading: Icon(icon, color: color),
          title: Text(title, style: TextStyle(color: color)),
          onTap: () {
            navigator.pop();
            onTap();
          },
        );

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                const Center(child: KurumiDragLine()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    [
                      '#${post.postId}',
                      downloadedSiteOf(post.siteUrl),
                      if (item.size case final size?)
                        Filesize.parse(size, round: 1),
                      _dateTime.format(post.downloadedAt),
                    ].join(' · '),
                    style: Kurumi.themeOf(sheetContext).textTheme.titleSmall,
                  ),
                ),
                if (item.size != null)
                  option(Symbols.open_in_full, strings.open, open),
                if (link != null) ...[
                  option(
                    Symbols.article,
                    strings.open_post_page,
                    () => launchExternalUrlString(link, launcher: launcher),
                  ),
                  option(
                    Symbols.link,
                    strings.copy_post_link,
                    () => AppClipboard.copyWithDefaultToast(context, link),
                  ),
                ],
                if (item.size != null && path != null)
                  option(
                    Symbols.share,
                    context.t.post.detail.share.file,
                    () => SharePlus.instance.share(
                      ShareParams(files: [XFile(path)]),
                    ),
                  ),
                if (post.tags case final tags? when tags.isNotEmpty)
                  option(
                    Symbols.sell,
                    strings.copy_tags,
                    () => AppClipboard.copyWithDefaultToast(context, tags),
                  ),
                const Divider(),
                option(
                  Symbols.playlist_remove,
                  strings.remove_from_list,
                  () => _remove(item, deleteFile: false),
                  color: scheme.error,
                ),
                if (item.size != null)
                  option(
                    Symbols.delete,
                    strings.delete_file,
                    () => _remove(item, deleteFile: true),
                    color: scheme.error,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _remove(DownloadedItem item, {required bool deleteFile}) async {
    final strings = context.t.download.gallery;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          deleteFile ? strings.delete_file_title : strings.remove_title,
        ),
        content: Text(
          deleteFile ? strings.delete_file_body : strings.remove_body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.t.generic.action.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              deleteFile
                  ? context.t.generic.action.delete
                  : strings.remove_from_list,
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    if ((deleteFile, item.post.filePath) case (true, final path?)) {
      try {
        await ref.read(appFileSystemProvider).deleteFileIfExists(path);
      } on FileSystemException {
        if (mounted) Kurumi.showErrorToast(context, strings.delete_failed);
        return;
      }
    }
    await ref.read(downloadHistoryProvider.notifier).forget(item.post.key);
  }
}

final _numbers = NumberFormat.decimalPattern();
final _dateTime = DateFormat.yMMMd().add_Hm();

IconData _sortIcon(DownloadedSort sort) => switch (sort) {
  DownloadedSort.newest => Symbols.arrow_downward,
  DownloadedSort.oldest => Symbols.arrow_upward,
  DownloadedSort.largest => Symbols.expand_content,
  DownloadedSort.smallest => Symbols.collapse_content,
};

String _sortLabel(BuildContext context, DownloadedSort sort) {
  final s = context.t.download.gallery;
  return switch (sort) {
    DownloadedSort.newest => s.sort_newest,
    DownloadedSort.oldest => s.sort_oldest,
    DownloadedSort.largest => s.sort_largest,
    DownloadedSort.smallest => s.sort_smallest,
  };
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.kindCounts,
    required this.kind,
    required this.onKind,
    required this.sites,
    required this.site,
    required this.onSite,
  });

  final Map<DownloadedKind, int> kindCounts;
  final DownloadedKind kind;
  final ValueChanged<DownloadedKind> onKind;
  final List<({String name, int count})> sites;
  final String? site;
  final ValueChanged<String?> onSite;

  @override
  Widget build(BuildContext context) {
    final strings = context.t.download.gallery;

    Widget row(List<Widget> chips) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Row(spacing: 8, children: chips),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row([
          for (final k in DownloadedKind.values)
            // Empty kinds stay listed so the chips don't move as you filter.
            ChoiceChip(
              avatar: Icon(
                _kindIcon(k),
                size: 18,
                color: _kindColor(context, k),
              ),
              label: Text(
                '${_kindLabel(context, k)} ${_numbers.format(kindCounts[k] ?? 0)}',
              ),
              selected: kind == k,
              showCheckmark: false,
              onSelected: (_) => onKind(k),
            ),
        ]),
        if (sites.length > 1)
          row([
            ChoiceChip(
              label: Text(strings.all_sites),
              selected: site == null,
              onSelected: (_) => onSite(null),
            ),
            for (final s in sites)
              ChoiceChip(
                label: Text('${s.name} ${_numbers.format(s.count)}'),
                selected: site == s.name,
                onSelected: (_) => onSite(site == s.name ? null : s.name),
              ),
          ]),
      ],
    );
  }
}

IconData _kindIcon(DownloadedKind kind) => switch (kind) {
  DownloadedKind.all => Symbols.apps,
  DownloadedKind.image => Symbols.image,
  DownloadedKind.gif => Symbols.gif_box,
  DownloadedKind.video => Symbols.movie,
  DownloadedKind.missing => Symbols.broken_image,
};

Color? _kindColor(BuildContext context, DownloadedKind kind) => switch (kind) {
  DownloadedKind.all => null,
  DownloadedKind.image => MediaTypeColors.image,
  DownloadedKind.gif => MediaTypeColors.gif,
  DownloadedKind.video => MediaTypeColors.video,
  DownloadedKind.missing => Kurumi.themeOf(context).colorScheme.error,
};

String _kindLabel(BuildContext context, DownloadedKind kind) {
  final s = context.t.download.gallery;
  return switch (kind) {
    DownloadedKind.all => s.kind_all,
    DownloadedKind.image => s.kind_image,
    DownloadedKind.gif => s.kind_gif,
    DownloadedKind.video => s.kind_video,
    DownloadedKind.missing => s.kind_missing,
  };
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.section, required this.count});

  final DownloadedSection section;
  final int count;

  @override
  Widget build(BuildContext context) {
    final s = context.t.download.gallery;
    final theme = Kurumi.themeOf(context);
    final title = switch (section) {
      SectionToday() => s.today,
      SectionYesterday() => s.yesterday,
      SectionThisWeek() => s.this_week,
      SectionMonth(:final year, :final month) => DateFormat.yMMMM().format(
        DateTime(year, month),
      ),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
      child: Row(
        spacing: 8,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            _numbers.format(count),
            style: TextStyle(color: theme.colorScheme.hintColor),
          ),
        ],
      ),
    );
  }
}

IconData _layoutIcon(DownloadedLayout layout) => switch (layout) {
  DownloadedLayout.grid => Symbols.grid_view,
  DownloadedLayout.masonry => Symbols.view_quilt,
  DownloadedLayout.list => Symbols.view_list,
};

class _DownloadedTile extends ConsumerWidget {
  const _DownloadedTile({
    required this.item,
    required this.layout,
    required this.onTap,
    required this.onLongPress,
  });

  final DownloadedItem item;
  final DownloadedLayout layout;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = item.post;
    final path = post.filePath;
    final exists = item.size != null && path != null;
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final masonry = layout == DownloadedLayout.masonry;
    final kind = kindOf(item);

    // The site's own profile, so its thumbnails load with the right headers.
    final host = _host(post.siteUrl);
    final auth =
        ref
            .watch(booruConfigProvider)
            .where((c) => Uri.tryParse(c.auth.url)?.host == host)
            .firstOrNull
            ?.auth ??
        ref.watchConfigAuth;

    final image = switch ((exists, post.isVideo, post.thumbnailUrl)) {
      (true, false, _) => Image.file(
        File(path!),
        fit: masonry ? BoxFit.fitWidth : BoxFit.cover,
        cacheWidth: 400,
        errorBuilder: (_, _, _) => const _NoPreview(),
      ),
      (_, _, final thumb?) when thumb.isNotEmpty => BooruImage(
        imageUrl: thumb,
        config: auth,
        forceCover: !masonry,
        fit: masonry ? BoxFit.fitWidth : null,
        retryOnError: true,
      ),
      _ => const _NoPreview(),
    };

    final thumbnail = ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Stack(
        fit: masonry ? StackFit.loose : StackFit.expand,
        children: [
          ColoredBox(color: colorScheme.surfaceContainerHigh, child: image),
          if (kind != MediaKind.image)
            Positioned(
              right: 4,
              bottom: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(
                    kind == MediaKind.gif ? Symbols.gif_box : Symbols.movie,
                    size: 18,
                    color: kind == MediaKind.gif
                        ? MediaTypeColors.gif
                        : MediaTypeColors.video,
                  ),
                ),
              ),
            ),
          if (!exists)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black45,
                child: Icon(Symbols.broken_image, color: colorScheme.error),
              ),
            ),
        ],
      ),
    );

    if (layout == DownloadedLayout.list) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        leading: SizedBox(width: 56, height: 56, child: thumbnail),
        title: Text('#${post.postId} · $host'),
        subtitle: Text(
          [
            _dateTime.format(post.downloadedAt),
            if (item.size case final size?) Filesize.parse(size, round: 1),
            if (post.tags case final tags? when tags.isNotEmpty) tags,
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: onTap,
        onLongPress: onLongPress,
      );
    }

    return Stack(
      children: [
        if (masonry) thumbnail else Positioned.fill(child: thumbnail),
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: onTap,
              onLongPress: onLongPress,
            ),
          ),
        ),
      ],
    );
  }
}

class _NoPreview extends StatelessWidget {
  const _NoPreview();

  @override
  Widget build(BuildContext context) => const AspectRatio(
    aspectRatio: 1,
    child: Center(child: Icon(Symbols.image_not_supported)),
  );
}

class _TagBackfillButton extends ConsumerWidget {
  const _TagBackfillButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tagBackfillProvider);
    final strings = context.t.download.gallery.backfill;

    return IconButton(
      tooltip: strings.title,
      onPressed: () => Kurumi.showModalBottomSheet(
        context: context,
        builder: (_) => const _TagBackfillSheet(),
      ),
      // The ring sits around the icon, so the bar doesn't move.
      icon: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(Symbols.sell),
          if (state.active)
            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }
}

class _TagBackfillSheet extends ConsumerWidget {
  const _TagBackfillSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tagBackfillProvider);
    final notifier = ref.watch(tagBackfillProvider.notifier);
    final strings = context.t.download.gallery.backfill;
    final theme = Kurumi.themeOf(context);
    final untagged = switch (ref.watch(downloadedItemsProvider)) {
      AsyncData(:final value) => value.where((i) => i.post.tags == null).length,
      _ => null,
    };
    final left = state.phase == TagBackfillPhase.idle ? untagged : state.left;
    final hours = switch (left) {
      final n? => (n * kTagBackfillSpacing.inSeconds / 3600).toStringAsFixed(1),
      null => '…',
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: KurumiDragLine()),
            const SizedBox(height: 12),
            Text(strings.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(strings.description(hours: hours)),
            const SizedBox(height: 12),
            Text(
              switch (state.phase) {
                TagBackfillPhase.idle => strings.left(
                  n: _numbers.format(left ?? 0),
                ),
                TagBackfillPhase.running => strings.running(
                  n: _numbers.format(state.left),
                ),
                TagBackfillPhase.waitingForWifi => strings.waiting_wifi,
                TagBackfillPhase.paused => strings.paused(
                  n: _numbers.format(state.left),
                ),
                TagBackfillPhase.done => strings.done,
              },
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              strings.counts(
                filled: _numbers.format(state.filled),
                gone: _numbers.format(state.notFound),
                failed: _numbers.format(state.failed),
              ),
              style: TextStyle(color: theme.colorScheme.hintColor),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: state.active
                  ? OutlinedButton.icon(
                      icon: const Icon(Symbols.pause),
                      label: Text(strings.pause),
                      onPressed: notifier.pause,
                    )
                  : FilledButton.icon(
                      icon: const Icon(Symbols.play_arrow),
                      label: Text(strings.start),
                      onPressed: (left ?? 0) == 0 ? null : notifier.start,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
