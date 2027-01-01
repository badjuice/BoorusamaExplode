// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../settings/providers.dart';
import '../providers/favorite_tag_counts.dart';
import '../types/favorite_tag.dart';

const _kJustFavorited = Duration(minutes: 1);

/// The favorite tag's post count on the current site, in a fixed-width slot
/// so the layout doesn't move when it arrives.
class FavoriteTagCount extends ConsumerWidget {
  const FavoriteTagCount({
    required this.tag,
    super.key,
    this.color,
    this.fontSize = 12,
  });

  final FavoriteTag tag;
  final Color? color;
  final double fontSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(
      settingsProvider.select((s) => s.showFavoriteTagCounts),
    );
    if (!enabled || tag.queryType != null) return const SizedBox.shrink();

    final config = ref.watchConfigAuth;
    final fresh = DateTime.now().difference(tag.createdAt) < _kJustFavorited;
    final count = switch (ref.watch(
      favoriteTagCountProvider((config, tag.name, fresh)),
    )) {
      AsyncData(value: final n?) => NumberFormat.compact().format(n),
      AsyncLoading() => '…',
      _ => null,
    };
    if (count == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.only(left: 6),
      constraints: BoxConstraints(minWidth: fontSize * 2.6 + 6),
      child: Text(
        count,
        textAlign: TextAlign.end,
        style: TextStyle(
          fontSize: fontSize,
          color: color ?? Kurumi.themeOf(context).colorScheme.hintColor,
        ),
      ),
    );
  }
}
