// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:selection_mode/selection_mode.dart';

// Project imports:
import '../../../../configs/config/types.dart';
import '../../../post/types.dart';
import '../../../../settings/providers.dart';
import '../routes/route_utils.dart';

class DefaultSelectableItem<T extends Post> extends ConsumerWidget {
  const DefaultSelectableItem({
    required this.index,
    required this.post,
    required this.item,
    required this.config,
    super.key,
    this.indicatorSize,
  });

  final int index;
  final T post;
  final Widget item;
  final double? indicatorSize;
  final BooruConfigAuth config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radius = ref.watch(
      imageListingSettingsProvider.select((v) => v.imageBorderRadius),
    );

    return SelectableBuilder(
      key: ValueKey(post.id),
      index: index,
      builder: (context, isSelected) {
        return KurumiSelectableItem(
          item: item,
          indicatorSize: indicatorSize,
          borderRadius: BorderRadius.circular(radius),
          isInSelectionMode: SelectionMode.of(context).isActive,
          isSelected: isSelected,
          onPreview: () => goToImagePreviewPage(
            context,
            post,
            config,
          ),
        );
      },
    );
  }
}
