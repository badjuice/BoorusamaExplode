// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:sliver_masonry_grid/sliver_masonry_grid.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../../configs/config/types.dart';
import '../../../configs/manage/providers.dart';
import '../../../downloads/history/providers.dart';
import '../../../downloads/history/types.dart';
import '../../../images/booru_image.dart';
import '../../../settings/providers.dart';
import 'downloaded_file_viewer.dart';

/// Every post the app has saved, newest first, across all sites.
final downloadedPostsProvider =
    FutureProvider.autoDispose<List<DownloadedPost>>((ref) async {
      // Refresh whenever something is downloaded or forgotten.
      ref.watch(downloadHistoryProvider);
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

class DownloadedPage extends ConsumerStatefulWidget {
  const DownloadedPage({super.key});

  @override
  ConsumerState<DownloadedPage> createState() => _DownloadedPageState();
}

class _DownloadedPageState extends ConsumerState<DownloadedPage> {
  String? _site;

  @override
  Widget build(BuildContext context) {
    final strings = context.t.download.gallery;
    final posts = ref.watch(downloadedPostsProvider);
    final layout = _layoutFrom(
      ref.watch(settingsProvider.select((s) => s.downloadedLayout)),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.title),
        actions: [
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
      body: switch (posts) {
        AsyncData(value: final items) when items.isEmpty => Center(
          child: Text(strings.empty),
        ),
        AsyncData(value: final items) => _buildBody(items, layout),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const Column(
          children: [LinearProgressIndicator(), Spacer()],
        ),
      },
    );
  }

  Widget _buildBody(List<DownloadedPost> items, DownloadedLayout layout) {
    final sites = {for (final p in items) _host(p.siteUrl)}.toList()..sort();
    final site = sites.contains(_site) ? _site : null;
    final shown = [
      for (final p in items)
        if (site == null || _host(p.siteUrl) == site) p,
    ];

    void open(int index) => openDownloadedFiles(
      context,
      [
        for (final p in shown)
          DownloadedFile(
            p.filePath ?? '',
            siteUrl: p.siteUrl,
            postId: p.postId,
            downloadedAt: p.downloadedAt,
          ),
      ],
      index,
    );

    Widget tile(int index) => _DownloadedTile(
      post: shown[index],
      layout: layout,
      onTap: () => open(index),
    );

    return CustomScrollView(
      slivers: [
        if (sites.length > 1)
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(
                      '${context.t.download.gallery.all_sites} '
                      '(${items.length})',
                    ),
                    selected: site == null,
                    onSelected: (_) => setState(() => _site = null),
                  ),
                  for (final s in sites)
                    ChoiceChip(
                      label: Text(
                        '$s (${items.where((p) => _host(p.siteUrl) == s).length})',
                      ),
                      selected: site == s,
                      onSelected: (_) => setState(() => _site = s),
                    ),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.all(4),
          sliver: switch (layout) {
            DownloadedLayout.grid => SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 160,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: shown.length,
              itemBuilder: (_, i) => tile(i),
            ),
            DownloadedLayout.masonry => SliverMasonryGrid.extent(
              maxCrossAxisExtent: 200,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childCount: shown.length,
              itemBuilder: (_, i) => tile(i),
            ),
            DownloadedLayout.list => SliverList.builder(
              itemCount: shown.length,
              itemBuilder: (_, i) => tile(i),
            ),
          },
        ),
      ],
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
    required this.post,
    required this.layout,
    required this.onTap,
  });

  final DownloadedPost post;
  final DownloadedLayout layout;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = post.filePath;
    final exists = path != null && File(path).existsSync();
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final masonry = layout == DownloadedLayout.masonry;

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
          if (post.isVideo)
            const Positioned(
              right: 4,
              bottom: 4,
              child: Icon(Symbols.play_circle, color: Colors.white),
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
        title: Text('#${post.postId}'),
        subtitle: Text(
          '$host · ${DateFormat.yMMMd().add_Hm().format(post.downloadedAt)}',
        ),
        trailing: post.isVideo ? const Icon(Symbols.movie) : null,
        onTap: onTap,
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
