// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../downloads/history/providers.dart';
import '../../../../downloads/history/types.dart';
import '../../../post/widgets.dart';

/// Shows that a post is downloaded or downloading; empty otherwise.
class PostDownloadedBadge extends ConsumerWidget {
  const PostDownloadedBadge({required this.downloadKey, super.key});

  final DownloadedPostKey downloadKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(postDownloadProgressProvider(downloadKey))
        case final progress?) {
      final colors = Kurumi.semanticColorsOf(context);

      return Container(
        width: 24,
        height: 24,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.overlayDim,
          borderRadius: const BorderRadius.all(Radius.circular(4)),
        ),
        child: CircularProgressIndicator(
          value: progress > 0 ? progress : null,
          strokeWidth: 2,
          color: colors.onOverlayDim,
        ),
      );
    }

    return switch (ref.watch(postDownloadStatusProvider(downloadKey))) {
      PostDownloadStatus.downloaded => const ImageOverlayIcon(
        icon: Symbols.offline_pin,
      ),
      PostDownloadStatus.pending => const ImageOverlayIcon(
        icon: Symbols.downloading,
      ),
      PostDownloadStatus.none => const SizedBox.shrink(),
    };
  }
}
