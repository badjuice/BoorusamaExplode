// Dart imports:
import 'dart:io';
import 'dart:ui' as ui;

// Package imports:
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:path/path.dart' as p;

// Project imports:
import '../../../configs/config/providers.dart';
import '../../../configs/config/types.dart';
import '../../../configs/manage/providers.dart';
import '../../../posts/details/routes.dart';
import '../../../posts/post/types.dart';
import '../data/link_import.dart';
import 'downloaded_file_viewer.dart';

/// Pixel size of an image file, read from its header without decoding it.
final _imageSizeProvider = FutureProvider.autoDispose.family<Size?, String>((
  ref,
  path,
) async {
  try {
    final buffer = await ui.ImmutableBuffer.fromFilePath(path);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final size = Size(
      descriptor.width.toDouble(),
      descriptor.height.toDouble(),
    );
    descriptor.dispose();
    buffer.dispose();
    return size;
  } catch (_) {
    return null;
  }
});

/// The profile that can open this file's post: the current one when it's on
/// the same site, else the first profile for that site.
BooruConfig? profileForSite(
  List<BooruConfig> configs,
  BooruConfig? current,
  String siteUrl,
) {
  final host = linkHostOf(siteUrl);
  if (host == null) return null;
  bool matches(BooruConfig c) => linkHostOf(c.url) == host;

  return switch (current) {
    final c? when matches(c) => c,
    _ => configs.where(matches).firstOrNull,
  };
}

void showDownloadedFileInfo(
  BuildContext context,
  DownloadedFile file, {
  Size? videoSize,
}) {
  Kurumi.showModalBottomSheet(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => _InfoSheet(file: file, videoSize: videoSize),
  );
}

class _InfoSheet extends ConsumerWidget {
  const _InfoSheet({required this.file, this.videoSize});

  final DownloadedFile file;
  final Size? videoSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.t.download.file_info;
    final stat = File(file.path).statSync();
    final exists = stat.type != FileSystemEntityType.notFound;
    final size = file.isVideo
        ? videoSize
        : ref.watch(_imageSizeProvider(file.path)).value;
    final dates = DateFormat.yMMMd().add_Hm();
    final siteUrl = file.siteUrl;
    final postId = file.postId;
    final profile = siteUrl == null
        ? null
        : profileForSite(
            ref.watch(booruConfigProvider),
            ref.watchConfig,
            siteUrl,
          );

    Widget row(IconData icon, String label, String? value) => ListTile(
      dense: true,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value ?? strings.unknown),
    );

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(
              file.name,
              style: Kurumi.themeOf(context).textTheme.titleMedium,
            ),
            trailing: IconButton(
              icon: const Icon(Symbols.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          row(
            Symbols.description,
            strings.format,
            p.extension(file.path).replaceFirst('.', '').toUpperCase(),
          ),
          row(
            Symbols.aspect_ratio,
            strings.dimensions,
            switch (size) {
              final s? => '${s.width.toInt()} × ${s.height.toInt()}',
              null => null,
            },
          ),
          row(
            Symbols.hard_drive,
            strings.size,
            exists ? _bytes(stat.size) : null,
          ),
          row(
            Symbols.download_done,
            strings.downloaded_at,
            switch (file.downloadedAt) {
              final d? => dates.format(d.toLocal()),
              null => exists ? dates.format(stat.modified) : null,
            },
          ),
          row(Symbols.public, strings.site, linkHostOf(siteUrl ?? '')),
          row(Symbols.tag, strings.post_id, postId?.toString()),
          ListTile(
            dense: true,
            leading: const Icon(Symbols.folder),
            title: Text(strings.path),
            subtitle: Text(file.path),
            trailing: IconButton(
              tooltip: strings.copy_path,
              icon: const Icon(Symbols.content_copy),
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: file.path)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton.icon(
              icon: const Icon(Symbols.open_in_new),
              label: Text(
                profile == null && postId != null
                    ? strings.no_profile
                    : strings.open_post,
              ),
              onPressed: switch ((profile, postId)) {
                (final config?, final id?) => () {
                  Navigator.of(context).pop();
                  goToSinglePostDetailsPage(
                    ref: ref,
                    postId: NumericPostId(id),
                    configSearch: BooruConfigSearch.fromConfig(config),
                  );
                },
                _ => null,
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _bytes(int n) => switch (n) {
  < 1024 => '$n B',
  < 1024 * 1024 => '${(n / 1024).toStringAsFixed(1)} KB',
  < 1024 * 1024 * 1024 => '${(n / 1024 / 1024).toStringAsFixed(1)} MB',
  _ => '${(n / 1024 / 1024 / 1024).toStringAsFixed(2)} GB',
};
