// Package imports:
import 'package:cache_manager/cache_manager.dart';
import 'package:extended_image/extended_image.dart'
    show ExtendedImageController;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:selection_mode/selection_mode.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../../configs/config/types.dart';
import '../../../../images/booru_image.dart';
import '../../../../settings/providers.dart';
import '../../../details/routes.dart';
import '../../../post/types.dart';
import '../../../post/widgets.dart';
import '../../widgets.dart';
import '../providers/providers.dart';
import '../types/grid_thumbnail_url_generator.dart';
import '../types/image_list_type.dart';
import 'post_grid_controller.dart';

class DefaultImageGridItem<T extends Post> extends StatelessWidget {
  const DefaultImageGridItem({
    required this.index,
    required this.autoScrollController,
    required this.controller,
    required this.useHero,
    required this.config,
    this.onTap,
    super.key,
    this.leadingIcons,
    this.imageUrl,
    this.imageCacheManager,
    this.imageConfig,
  });

  final int index;
  final AutoScrollController autoScrollController;
  final PostGridController<T> controller;
  final bool useHero;
  final VoidCallback? onTap;
  final List<Widget>? leadingIcons;
  final String? imageUrl;
  final ImageCacheManager? imageCacheManager;
  final BooruConfigAuth config;
  final BooruConfigAuth? imageConfig;

  @override
  Widget build(BuildContext context) {
    final selectionModeController = SelectionMode.of(context);

    return ListenableBuilder(
      listenable: selectionModeController,
      builder: (context, _) => ValueListenableBuilder(
        valueListenable: controller.itemsNotifier,
        builder: (_, posts, _) {
          final multiSelect = selectionModeController.isActive;
          final post = posts[index];
          return HeroMode(
            enabled: useHero,
            child: KurumiHero(
              tag: '${post.id}_hero',
              child: ExplicitContentBlockOverlay(
                rating: post.rating,
                child: Builder(
                  builder: (context) {
                    final item = Consumer(
                      builder: (_, ref, _) {
                        final config = ref.watchConfigAuth;

                        final gridThumbnailUrlBuilder = ref.watch(
                          gridThumbnailUrlGeneratorProvider(config),
                        );

                        final thumbnailSettings = ref.watch(
                          gridThumbnailSettingsProvider(config),
                        );
                        final media = imageUrl != null
                            ? GridThumbnailMedia(
                                url: imageUrl!,
                                aspectRatio: post.aspectRatio,
                                placeholderUrl: post.thumbnailImageUrl,
                                placeholderAspectRatio: post.aspectRatio,
                              )
                            : gridThumbnailUrlBuilder.resolve(
                                post,
                                settings: thumbnailSettings,
                              );

                        return SliverPostGridImageGridItem(
                          post: post,
                          index: index,
                          multiSelectEnabled: multiSelect,
                          onTap:
                              onTap ??
                              () {
                                goToPostDetailsPageFromController(
                                  ref: ref,
                                  controller: controller,
                                  initialIndex: index,
                                  scrollController: autoScrollController,
                                  initialThumbnailUrl: media.url,
                                );
                              },
                          quickActionButton: !multiSelect
                              ? DefaultImagePreviewQuickActions(
                                  post: post,
                                )
                              : null,
                          autoScrollOptions: AutoScrollOptions(
                            controller: autoScrollController,
                            index: index,
                          ),
                          score: post.score,
                          image: _Image(
                            post: post,
                            media: media,
                            imageCacheManager: imageCacheManager,
                            config: imageConfig,
                          ),
                          leadingIcons: leadingIcons,
                        );
                      },
                    );

                    return Consumer(
                      builder: (_, ref, _) => DefaultTagListPrevewTooltip(
                        post: post,
                        config: config,
                        child: DefaultSelectableItem(
                          index: index,
                          post: post,
                          item: item,
                          config: config,
                          indicatorSize: ref.watch(
                            selectionIndicatorSizeProvider,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Image<T extends Post> extends ConsumerWidget {
  const _Image({
    required this.post,
    required this.media,
    super.key,
    this.imageCacheManager,
    this.config,
  });

  final Post post;
  final GridThumbnailMedia media;
  final ImageCacheManager? imageCacheManager;
  final BooruConfigAuth? config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageBorderRadius = ref.watch(
      imageListingSettingsProvider.select((v) => v.imageBorderRadius),
    );
    final imageListType = ref.watch(
      imageListingSettingsProvider.select((v) => v.imageListType),
    );

    // Without a url the tile would stay an empty box for good, which on
    // dark themes reads as a gap in the results.
    if (media.url.isEmpty) {
      return _NoPreviewTile(
        post: post,
        aspectRatio: imageListType.isCropped || imageListType.isList
            ? null
            : media.aspectRatio ?? 1,
        borderRadius: BorderRadius.circular(imageBorderRadius),
      );
    }

    if (imageListType == ImageListType.masonry && media.aspectRatio == null) {
      return _MeasuredMasonryImage(
        media: media,
        config: config ?? ref.watchConfigAuth,
        borderRadius: BorderRadius.circular(imageBorderRadius),
        imageCacheManager: imageCacheManager,
      );
    }

    return BooruImage(
      config: config ?? ref.watchConfigAuth,
      aspectRatio: media.aspectRatio,
      imageUrl: media.url,
      borderRadius: BorderRadius.circular(
        imageBorderRadius,
      ),
      forceCover: imageListType.isCropped || imageListType.isList,
      fit: imageListType == ImageListType.classic ? BoxFit.contain : null,
      placeholderUrl: media.placeholderUrl,
      placeholderAspectRatio: media.placeholderAspectRatio,
      placeholderFit: media.placeholderFit,
      imageCacheManager: imageCacheManager,
      loadingIndicator: ImageLoadingIndicator.spinner,
      retryOnError: true,
    );
  }
}

/// Shapes learned from loaded thumbnails, for posts the site lists without
/// their size.
final _measuredAspectRatios = <String, double>{};

/// A masonry tile for a post without a known size. It starts square, takes
/// the thumbnail's shape once it loads, and keeps it for the session.
class _MeasuredMasonryImage extends StatefulWidget {
  const _MeasuredMasonryImage({
    required this.media,
    required this.config,
    required this.borderRadius,
    this.imageCacheManager,
  });

  final GridThumbnailMedia media;
  final BooruConfigAuth config;
  final BorderRadius borderRadius;
  final ImageCacheManager? imageCacheManager;

  @override
  State<_MeasuredMasonryImage> createState() => _MeasuredMasonryImageState();
}

class _MeasuredMasonryImageState extends State<_MeasuredMasonryImage> {
  final _controller = ExtendedImageController();

  @override
  void initState() {
    super.initState();
    _controller.imageInfo.addListener(_measure);
  }

  void _measure() {
    final image = _controller.imageInfo.value?.image;
    if (image == null || image.width <= 0 || image.height <= 0) return;
    final ratio = image.width / image.height;
    if (_measuredAspectRatios[widget.media.url] == ratio) return;
    _measuredAspectRatios[widget.media.url] = ratio;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.imageInfo.removeListener(_measure);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = _measuredAspectRatios[widget.media.url];

    return AspectRatio(
      aspectRatio: ratio ?? 1,
      child: BooruImage(
        config: widget.config,
        aspectRatio: ratio ?? 1,
        imageUrl: widget.media.url,
        borderRadius: widget.borderRadius,
        forceCover: true,
        placeholderUrl: widget.media.placeholderUrl,
        placeholderAspectRatio: widget.media.placeholderAspectRatio,
        placeholderFit: widget.media.placeholderFit,
        imageCacheManager: widget.imageCacheManager,
        loadingIndicator: ImageLoadingIndicator.spinner,
        retryOnError: true,
        controller: _controller,
      ),
    );
  }
}

class _NoPreviewTile extends StatelessWidget {
  const _NoPreviewTile({
    required this.post,
    required this.aspectRatio,
    required this.borderRadius,
  });

  final Post post;
  final double? aspectRatio;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Kurumi.themeOf(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.6);
    final tile = DecoratedBox(
      decoration: BoxDecoration(
        // Tinted from the text colour, so it shows on AMOLED black too.
        color: scheme.onSurface.withValues(alpha: 0.08),
        borderRadius: borderRadius,
        border: Border.all(color: scheme.onSurface.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Symbols.hide_image, color: muted),
            const SizedBox(height: 4),
            Text(
              context.t.post.no_preview,
              style: TextStyle(color: muted, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Flexible(
              child: Text(
                post.tags.take(4).join(' '),
                style: TextStyle(color: muted, fontSize: 11),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );

    return switch (aspectRatio) {
      final ratio? => AspectRatio(aspectRatio: ratio, child: tile),
      null => tile,
    };
  }
}
