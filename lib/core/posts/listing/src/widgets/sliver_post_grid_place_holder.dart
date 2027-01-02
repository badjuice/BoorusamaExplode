// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:sliver_masonry_grid/sliver_masonry_grid.dart';

// Project imports:
import '../../../../images/utils.dart';
import '../_internal/post_list_row.dart';
import '../_internal/raw_post_grid.dart';
import '../types/image_list_type.dart';

class SliverPostGridPlaceHolder extends ConsumerWidget {
  const SliverPostGridPlaceHolder({
    super.key,
    this.padding,
    this.listType,
    this.spacing,
    this.aspectRatio,
    this.placeholderAspectRatio,
    this.borderRadius,
    this.postsPerPage,
  });

  final EdgeInsetsGeometry? padding;
  final ImageListType? listType;
  final double? spacing;
  final double? aspectRatio;
  final double? placeholderAspectRatio;
  final BorderRadius? borderRadius;
  final int? postsPerPage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageListType = listType ?? ImageListType.standard;
    final imageGridSpacing = spacing ?? 4;
    final imageBorderRadius = borderRadius ?? BorderRadius.zero;
    final imageGridAspectRatio = aspectRatio ?? 1;
    final perPage = postsPerPage ?? 20;
    final constraints = PostGridConstraints.of(context);

    return SliverPadding(
      padding: const EdgeInsets.only(
        top: 8,
      ),
      sliver: Builder(
        builder: (context) {
          final crossAxisCount = constraints?.crossAxisCount ?? 3;

          return switch (imageListType) {
            ImageListType.compactList ||
            ImageListType.detailedList ||
            ImageListType.minimalList => SliverList.separated(
              itemCount: perPage,
              separatorBuilder: (_, _) => SizedBox(
                height: imageListType == ImageListType.minimalList ? 4 : 8,
              ),
              itemBuilder: (context, index) {
                final size = postListRowHeight(imageListType);

                return Row(
                  children: [
                    SizedBox.square(
                      dimension: size,
                      child: createRandomPlaceholderContainer(
                        context,
                        borderRadius: imageBorderRadius,
                        aspectRatio: 1,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: SizedBox.shrink()),
                  ],
                );
              },
            ),
            ImageListType.masonry => SliverMasonryGrid.count(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: imageGridSpacing,
              crossAxisSpacing: imageGridSpacing,
              childCount: perPage,
              addRepaintBoundaries: false,
              addAutomaticKeepAlives: false,
              addSemanticIndexes: false,
              itemBuilder: (context, index) {
                return createRandomPlaceholderContainer(
                  context,
                  borderRadius: imageBorderRadius,
                  aspectRatio: placeholderAspectRatio,
                );
              },
            ),
            _ => SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                childAspectRatio: imageListType == ImageListType.squares
                    ? 1
                    : imageGridAspectRatio,
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: imageGridSpacing,
                crossAxisSpacing: imageGridSpacing,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, _) => KurumiImagePlaceholder(
                  borderRadius: imageBorderRadius,
                ),
                childCount: perPage,
                addRepaintBoundaries: false,
                addAutomaticKeepAlives: false,
                addSemanticIndexes: false,
              ),
            ),
          };
        },
      ),
    );
  }
}
