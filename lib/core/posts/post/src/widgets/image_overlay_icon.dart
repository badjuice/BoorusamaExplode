// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

/// Badge colours for the media type on thumbnails.
abstract final class MediaTypeColors {
  static final video = Colors.red.shade700.withValues(alpha: 0.9);
  static final gif = Colors.deepPurple.shade400.withValues(alpha: 0.9);
  static final image = Colors.blue.shade700.withValues(alpha: 0.85);
}

class ImageOverlayIcon extends StatelessWidget {
  const ImageOverlayIcon({
    required this.icon,
    super.key,
    this.size,
    this.color,
  });

  final IconData icon;
  final double? size;

  /// Background that marks the kind of badge; the icon turns white on it.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Kurumi.semanticColorsOf(context);

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: color ?? colors.overlayDim,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Icon(
        icon,
        color: color != null ? Colors.white : colors.onOverlayDim,
        size: size ?? 18,
        weight: 700,
      ),
    );
  }
}
