// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/widgets.dart';
import 'package:i18n/i18n.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/material.dart';
import 'package:sliver_tools/sliver_tools.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../../search/search/routes.dart';
import '../../../tags/tag/providers.dart';
import '../../../tags/tag/widgets.dart';
import '../../../widgets/booru_visibility_detector.dart';
import '../../details/providers.dart';
import '../../details/types.dart';
import '../../listing/providers.dart';
import '../../post/types.dart';
import 'sliver_details_post_list.dart';

class UploaderPostsSection<T extends Post> extends ConsumerStatefulWidget {
  const UploaderPostsSection({
    super.key,
    this.limit,
    this.filterQuery,
    required this.query,
    this.countPosts = false,
  });

  final PreviewLimit? limit;
  final UploaderQuery? query;
  final PostFilterQuery<T>? filterQuery;

  /// Counts the uploader's posts from the site's search pages.
  final bool countPosts;

  @override
  ConsumerState<UploaderPostsSection<T>> createState() =>
      _UploaderPostsSectionState<T>();
}

class _UploaderPostsSectionState<T extends Post>
    extends ConsumerState<UploaderPostsSection<T>> {
  late final VisibilityController _visController;
  var _seen = false;

  @override
  void initState() {
    super.initState();
    _visController = VisibilityController()..addListener(_onVisibility);
  }

  void _onVisibility() {
    if (_seen || !_visController.isVisible) return;
    setState(() => _seen = true);
  }

  @override
  void dispose() {
    _visController
      ..removeListener(_onVisibility)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watchConfigAuth;

    final thumbUrlBuilder = ref.watch(gridThumbnailUrlGeneratorProvider(auth));
    final thumbSettings = ref.watch(gridThumbnailSettingsProvider(auth));
    final effectiveLimit = widget.limit ?? const LimitedPreview.progressive();

    return MultiSliver(
      children: [
        if (widget.query case final q?)
          SliverToBoxAdapter(
            child: BooruVisibilityDetector(
              childKey: Key('uploader-posts-${q.resolveTag()}'),
              controller: _visController,
            ),
          ),
        if (widget.query case final q?)
          SliverDetailsPostList(
            onTap: () {
              _goToUploaderPage(q);
            },
            tag: q.resolveDisplayName(),
            subtitle: switch (widget.countPosts && _seen) {
              true => switch (ref.watch(
                autoExactTagCountProvider((auth, q.resolveTag())),
              )) {
                AsyncData(value: final n?) =>
                  context.t.post.detail.uploader_post_count(
                    n: NumberFormat.decimalPattern().format(n),
                  ),
                _ => context.t.post.detail.uploader,
              },
              false => context.t.post.detail.uploader,
            },
            header: (header) =>
                GeneralTagContextMenu(tag: q.resolveTag(), child: header),
            child: ListenableBuilder(
              listenable: _visController,
              builder: (context, child) => _visController.isVisible
                  ? ref
                        .watch(
                          detailsPostsProvider(
                            (
                              ref.watchConfigFilter,
                              ref.watchConfigSearch,
                              q.resolveTag(),
                              widget.filterQuery ?? postFilterQueryNone,
                            ),
                          ),
                        )
                        .maybeWhen(
                          data: (data) => data.isNotEmpty
                              ? SliverPreviewPostGrid(
                                  posts: data,
                                  auth: auth,
                                  limit: effectiveLimit,
                                  imageUrl: (p) => thumbUrlBuilder
                                      .resolve(
                                        p,
                                        settings: thumbSettings,
                                      )
                                      .url,
                                  onShowAll: () => _goToUploaderPage(q),
                                )
                              : const SliverSizedBox(),
                          orElse: () => SliverPreviewPostGridPlaceholder(
                            limit: effectiveLimit,
                          ),
                        )
                  : SliverPreviewPostGridPlaceholder(
                      limit: effectiveLimit,
                    ),
            ),
          ),
      ],
    );
  }

  void _goToUploaderPage(UploaderQuery query) {
    goToSearchPage(ref, tag: query.resolveTag());
  }
}
