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
/// whether to cancel; once saved it reads "Already downloaded" and asks
/// before downloading a second copy.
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
        title: strings.already_downloaded,
        onTap: () => _confirmDownloadAgain(context),
      ),
      (null, PostDownloadStatus.none) => KurumiContextMenuTile(
        icon: Symbols.download,
        title: strings.download,
        onTap: onDownload,
      ),
    };
  }

  Future<void> _confirmDownloadAgain(BuildContext context) async {
    final strings = context.t.download;
    final again = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.download_again_title),
        content: Text(strings.download_again_body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.t.generic.action.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.download_again),
          ),
        ],
      ),
    );
    if (again ?? false) onDownload();
  }
}
