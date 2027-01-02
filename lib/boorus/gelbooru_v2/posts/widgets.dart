// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:foundation/widgets.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:sliver_tools/sliver_tools.dart';

// Project imports:
import '../../../core/configs/config/providers.dart';
import '../../../core/posts/details/routes.dart';
import '../../../core/posts/details/types.dart';
import '../../../core/posts/details/widgets.dart';
import '../../../core/posts/details_parts/types.dart';
import '../../../core/posts/details_parts/widgets.dart';
import '../../../core/posts/post/types.dart';
import '../../../core/router.dart';
import '../../../core/search/search/routes.dart';
import '../../../core/tags/tag/providers.dart';
import '../../../core/tags/tag/widgets.dart';
import '../gelbooru_v2_provider.dart';
import 'providers.dart';
import 'types.dart';

class GelbooruV2PostDetailsPage extends ConsumerWidget {
  const GelbooruV2PostDetailsPage({
    required this.payload,
    super.key,
  });

  final DetailsRouteContext payload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configSearch = ref.watchConfigSearch;

    final postId = payload.posts.getOrNull(payload.initialIndex)?.id;

    if (postId == null) {
      return InvalidPage(message: 'Invalid post: $postId');
    }

    final gelbooruV2 = ref.watch(gelbooruV2Provider);

    final thumbnailOnly =
        gelbooruV2
            .getCapabilitiesForSite(configSearch.auth.url)
            ?.posts
            ?.thumbnailOnly ??
        false;

    final posts = payload.posts.map((e) => e as GelbooruV2Post).toList();

    return PostDetailsScope<GelbooruV2Post>(
      initialIndex: payload.initialIndex,
      initialThumbnailUrl: payload.initialThumbnailUrl,
      posts: posts,
      scrollController: payload.scrollController,
      dislclaimer: payload.dislclaimer,
      // Listing entries of thumbnail-only sites lack the real file url and
      // most metadata, so each post page is fetched as it comes into view.
      postResolver: thumbnailOnly
          ? (post) async {
              final provider = gelbooruV2PostProvider(
                (NumericPostId(post.id), configSearch),
              );

              return switch (await ref.read(provider.future)) {
                final GelbooruV2Post p => p,
                _ => () {
                  ref.invalidate(provider);
                  return null;
                }(),
              };
            }
          : null,
      child: const DefaultPostDetailsPage<GelbooruV2Post>(),
    );
  }
}

class GelbooruV2UploaderFileDetailTile extends ConsumerWidget {
  const GelbooruV2UploaderFileDetailTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = InheritedPost.of<GelbooruV2Post>(context);
    final uploaderName = post.uploaderName;

    return switch (uploaderName) {
      null => const SizedBox.shrink(),
      final name => UploaderFileDetailTile(
        uploaderName: name,
        onSearch: switch (ref.watch(gelbooruV2UploaderQueryProvider(post))) {
          final query? => () => goToSearchPage(
            ref,
            tag: query.resolveTag(),
          ),
          _ => null,
        },
      ),
    };
  }
}

const _kUploaderRowHeight = 32.0;

/// The uploader as a small badge under the toolbar. The row keeps its height
/// while the name loads, so nothing below it moves.
class GelbooruV2UploaderBadgeRow extends ConsumerWidget {
  const GelbooruV2UploaderBadgeRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = InheritedPost.of<GelbooruV2Post>(context);
    final query = ref.watch(gelbooruV2UploaderQueryProvider(post));

    return SizedBox(
      height: _kUploaderRowHeight,
      child: switch ((post.uploaderName, query)) {
        (final name?, final q?) => Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: GeneralTagContextMenu(
              tag: q.resolveTag(),
              child: _UploaderBadge(
                name: name,
                count: ref.watch(
                  exactTagCountProvider((ref.watchConfigAuth, q.resolveTag())),
                ),
                onTap: () => goToSearchPage(ref, tag: q.resolveTag()),
              ),
            ),
          ),
        ),
        _ => null,
      },
    );
  }
}

class _UploaderBadge extends StatelessWidget {
  const _UploaderBadge({
    required this.name,
    required this.count,
    required this.onTap,
  });

  final String name;
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    return Material(
      color: colorScheme.surfaceContainerHighest,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(
                Symbols.person,
                size: 14,
                color: colorScheme.primary,
              ),
              Flexible(
                child: Text(
                  name.replaceAll('_', ' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              if (count case final n?)
                Text(
                  NumberFormat.compact().format(n),
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.hintColor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class GelbooruV2RelatedPostsSection extends ConsumerWidget {
  const GelbooruV2RelatedPostsSection({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = InheritedPost.of<GelbooruV2Post>(context);

    return post.hasParent
        ? ref
              .watch(
                gelbooruV2ChildPostsProvider(
                  (ref.watchConfigFilter, ref.watchConfigSearch, post),
                ),
              )
              .maybeWhen(
                data: (data) => SliverRelatedPostsSection(
                  title: 'Child posts',
                  posts: data,
                  imageUrl: (post) => post.sampleImageUrl,
                  onViewAll: () => goToSearchPage(
                    ref,
                    tag: post.relationshipQuery,
                  ),
                  onTap: (index) => goToPostDetailsPageFromPosts(
                    ref: ref,
                    posts: data,
                    initialIndex: index,
                    initialThumbnailUrl: data[index].sampleImageUrl,
                  ),
                ),
                orElse: () => const SliverSizedBox.shrink(),
              )
        : const SliverSizedBox.shrink();
  }
}

class GelbooruV2UploaderPostsSection extends ConsumerWidget {
  const GelbooruV2UploaderPostsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = InheritedPost.of<GelbooruV2Post>(context);

    return UploaderPostsSection<GelbooruV2Post>(
      countPosts: true,
      query: ref.watch(
        gelbooruV2UploaderQueryProvider(post),
      ),
    );
  }
}

final kGelbooruV2PostDetailsUIBuilder = PostDetailsUIBuilder(
  preview: {
    DetailsPart.toolbar: (context) =>
        const DefaultInheritedPostActionToolbar<GelbooruV2Post>(),
  },
  full: {
    DetailsPart.toolbar: (context) => MultiSliver(
      children: const [
        DefaultInheritedPostActionToolbar<GelbooruV2Post>(),
        SliverToBoxAdapter(child: GelbooruV2UploaderBadgeRow()),
      ],
    ),
    DetailsPart.source: (context) =>
        const DefaultInheritedSourceSection<GelbooruV2Post>(),
    DetailsPart.tags: (context) =>
        const DefaultInheritedTagsTile<GelbooruV2Post>(),
    DetailsPart.fileDetails: (context) =>
        const DefaultInheritedFileDetailsSection<GelbooruV2Post>(
          uploader: GelbooruV2UploaderFileDetailTile(),
        ),
    DetailsPart.artistPosts: (context) =>
        const DefaultInheritedArtistPostsSection<GelbooruV2Post>(),
    DetailsPart.uploaderPosts: (context) =>
        const GelbooruV2UploaderPostsSection(),
    DetailsPart.relatedPosts: (context) =>
        const GelbooruV2RelatedPostsSection(),
    DetailsPart.characterList: (context) =>
        const DefaultInheritedCharacterPostsSection<GelbooruV2Post>(),
  },
);
