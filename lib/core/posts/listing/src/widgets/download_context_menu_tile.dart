// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../downloads/history/providers.dart';
import '../../../../downloads/history/types.dart';
import '../../../../downloads/history/widgets.dart';
import '../../../post/types.dart';

/// Download entry of a post's long-press menu. While the post downloads it
/// reads "Downloading (NN%)", updated as bytes arrive, and tapping it asks
/// whether to cancel; once saved it offers to download again.
class DownloadContextMenuTile extends ConsumerWidget {
  const DownloadContextMenuTile({
    required this.post,
    required this.onDownload,
    super.key,
  });

  final Post post;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (siteUrl: ref.watchConfigAuth.url, postId: post.id);
    final status = ref.watch(postDownloadStatusProvider(key));
    final progress = ref.watch(postDownloadProgressProvider(key));
    final strings = context.t.download;

    return switch ((progress, status)) {
      (final p?, _) => KurumiContextMenuTile(
        icon: Symbols.downloading,
        iconColor: Colors.lightBlueAccent,
        title: p > 0
            ? strings.downloading_percent(percent: (p * 100).floor())
            : strings.waiting_to_download,
        onTap: () => promptCancelPostDownload(context, key),
      ),
      (null, PostDownloadStatus.pending) => KurumiContextMenuTile(
        icon: Symbols.downloading,
        iconColor: Colors.lightBlueAccent,
        title: strings.waiting_to_download,
        onTap: () => promptCancelPostDownload(context, key),
      ),
      (null, PostDownloadStatus.downloaded) => KurumiContextMenuTile(
        icon: Symbols.download_done,
        iconColor: Colors.greenAccent,
        title: strings.download_again,
        onTap: onDownload,
      ),
      (null, PostDownloadStatus.none) => KurumiContextMenuTile(
        icon: Symbols.download,
        title: strings.download,
        onTap: onDownload,
      ),
    };
  }
}
