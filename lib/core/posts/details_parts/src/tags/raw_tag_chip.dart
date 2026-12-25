// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:

class RawTagChip extends StatelessWidget {
  const RawTagChip({
    required this.text,
    super.key,
    this.subtitle,
    this.onTap,
    this.maxWidth,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    this.maxTextLength = 30,
    this.favorite = false,
  });

  /// Shows a star before the name for tags in the favorite tags list.
  final bool favorite;

  final String text;
  final int maxTextLength;
  final String? subtitle;
  final VoidCallback? onTap;
  final double? maxWidth;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.widthOf(context);
    final baseStyle =
        Kurumi.themeOf(context).textTheme.bodyMedium ??
        DefaultTextStyle.of(context).style;
    final labelStyle = baseStyle.copyWith(
      color: foregroundColor,
      fontWeight: FontWeight.w600,
      height: 1,
    );
    final labelFontSize = labelStyle.fontSize ?? 14;

    return KurumiRawCompactChip(
      onTap: onTap,
      padding: padding,
      foregroundColor: foregroundColor,
      backgroundColor: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: borderColor != null
            ? BorderSide(color: borderColor!)
            : BorderSide.none,
      ),
      label: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? screenWidth * 0.7,
        ),
        child: RichText(
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          strutStyle: StrutStyle(
            fontSize: labelFontSize,
            height: 1,
            forceStrutHeight: true,
          ),
          textHeightBehavior: const TextHeightBehavior(
            applyHeightToFirstAscent: false,
            applyHeightToLastDescent: false,
          ),
          text: TextSpan(
            style: labelStyle,
            children: [
              if (favorite)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 3),
                    child: Icon(
                      Symbols.star,
                      fill: 1,
                      size: labelFontSize,
                      color: Colors.amber,
                    ),
                  ),
                ),
              TextSpan(text: _truncateText(text, maxTextLength)),
              if (subtitle != null)
                TextSpan(
                  text: '  $subtitle',
                  style: Kurumi.themeOf(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: Kurumi.themeOf(context).brightness.isLight
                        ? Colors.white.withValues(alpha: 0.85)
                        : Colors.grey.withValues(alpha: 0.85),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _truncateText(String text, int maxLength) =>
      text.length > maxLength ? '${text.substring(0, maxLength)}...' : text;
}
