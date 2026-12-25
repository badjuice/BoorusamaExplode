// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../configs/config/types.dart';
import '../../../../tags/categories/providers.dart';
import '../../../../tags/favorites/providers.dart';
import '../../../../tags/tag/providers.dart';
import '../../../../tags/tag/types.dart';
import '../../../../themes/colors/providers.dart';
import 'raw_tag_chip.dart';

class TagChip extends ConsumerWidget {
  const TagChip({
    required this.text,
    required this.auth,
    super.key,
    this.category,
    this.postCount,
    this.onTap,
    this.maxWidth,
    this.fallbackColor,
    this.colorOverride,
    this.transformText = false,
    this.showPostCount = true,
    this.rawName,
  });

  final String text;

  /// The tag as stored, used to look it up in the favorite tags. Defaults to
  /// [text].
  final String? rawName;
  final String? category;
  final int? postCount;
  final BooruConfigAuth auth;
  final VoidCallback? onTap;
  final double? maxWidth;
  final Color? fallbackColor;
  final Color? colorOverride;
  final bool transformText;
  final bool showPostCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = _resolveColors(ref);
    final displayText = transformText
        ? text.toLowerCase().replaceAll('_', ' ')
        : text;
    final loginDetails = ref.watch(booruLoginDetailsProvider(auth));

    final name = rawName ?? text;
    final exactCount = ref.watch(exactTagCountProvider((auth, name)));
    final subtitle = _buildSubtitle(loginDetails, exactCount);
    final favorite = ref.watch(
      favoriteTagsProvider.select((tags) => tags.any((t) => t.name == name)),
    );

    return RawTagChip(
      text: displayText,
      subtitle: subtitle,
      onTap: onTap,
      maxWidth: maxWidth,
      backgroundColor: colors?.backgroundColor,
      foregroundColor: colors?.foregroundColor,
      borderColor: colors?.borderColor,
      favorite: favorite,
    );
  }

  KurumiChipColors? _resolveColors(WidgetRef ref) {
    // Priority: colorOverride → category → fallbackColor
    if (colorOverride != null) {
      return ref.watch(booruChipColorsProvider).fromColor(colorOverride);
    }

    if (category != null) {
      return ref.watch(
        chipColorsFromTagStringProvider((auth, category!)),
      );
    }

    return ref.watch(booruChipColorsProvider).fromColor(fallbackColor);
  }

  String? _buildSubtitle(BooruLoginDetails loginDetails, int? exactCount) {
    if (!showPostCount || loginDetails.hasStrictSFW) return null;

    return switch ((exactCount, postCount)) {
      (final exact?, _) => NumberFormat.compact().format(exact),
      (_, final count?) when count > 0 =>
        // The site's own counter; it drifts from what a search finds.
        hasUnreliableTagCounts(auth.url)
            ? '~${NumberFormat.compact().format(count)}'
            : NumberFormat.compact().format(count),
      _ => null,
    };
  }
}

class AutoCategoryTagChip extends ConsumerWidget {
  const AutoCategoryTagChip({
    required this.text,
    required this.auth,
    super.key,
    this.onTap,
    this.maxWidth,
    this.fallbackColor,
    this.colorOverride,
    this.transformText = true,
  });

  final String text;
  final BooruConfigAuth auth;
  final VoidCallback? onTap;
  final double? maxWidth;
  final Color? fallbackColor;
  final Color? colorOverride;
  final bool transformText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(booruTagTypeProvider((auth, text))).valueOrNull;

    return TagChip(
      text: text,
      auth: auth,
      category: category,
      onTap: onTap,
      maxWidth: maxWidth,
      fallbackColor: fallbackColor,
      colorOverride: colorOverride,
      transformText: transformText,
      showPostCount: false, // Auto category lookup doesn't provide post count
    );
  }
}
