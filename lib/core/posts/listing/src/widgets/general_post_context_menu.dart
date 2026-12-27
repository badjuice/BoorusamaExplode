// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:selection_mode/selection_mode.dart';

// Project imports:
import '../../../../../foundation/url_launcher.dart';
import '../../../../bookmarks/providers.dart';
import '../../../../bookmarks/types.dart';
import '../../../../boorus/engine/providers.dart';
import '../../../../configs/config/providers.dart';
import '../../../../downloads/downloader/providers.dart';
import '../../../../router.dart';
import '../../../../tags/show/routes.dart';
import '../../../favorites/widgets.dart';
import '../../../post/providers.dart';
import '../../../post/types.dart';
import 'download_context_menu_tile.dart';
import 'post_grid_controller.dart';

class GeneralPostContextMenu extends ConsumerWidget {
  const GeneralPostContextMenu({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
  });

  final PostGridController<Post> controller;
  final Widget child;

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booruConfig = ref.watchConfigAuth;
    final loginDetails = ref.watch(booruLoginDetailsProvider(booruConfig));
    final bookmarkStateAsync = ref.watch(bookmarkProvider);
    final commentPageBuilder = ref
        .watch(booruBuilderProvider(booruConfig))
        ?.commentPageBuilder;
    final postLinkGenerator = ref.watch(postLinkGeneratorProvider(booruConfig));
    final selectionModeController = SelectionMode.maybeOf(context);
    final feedbackContext = context;

    final isBookmarkLoading = bookmarkStateAsync.isLoading;
    final downloadNotifier = ref.watch(
      downloadNotifierProvider(
        ref.watch(
          downloadNotifierParamsProvider((
            booruConfig,
            ref.watchConfigDownload,
          )),
        ),
      ).notifier,
    );

    return ValueListenableBuilder(
      valueListenable: controller.itemsNotifier,
      builder: (context, posts, _) {
        final post = posts[index];
        final isBookmarked =
            bookmarkStateAsync.valueOrNull?.isBookmarked(
              post,
              booruConfig.booruIdHint,
            ) ??
            false;

        return KurumiContextMenu(
          menuItemsBuilder: (context) => [
            DownloadContextMenuTile(
              post: post,
              onDownload: () => downloadNotifier.download(post),
            ),
            if (!isBookmarked)
              KurumiContextMenuTile(
                icon: Symbols.bookmark_add,
                title: context.t.post.detail.add_to_bookmark,
                enabled: !isBookmarkLoading,
                onTap: isBookmarkLoading
                    ? null
                    : () {
                        ref.bookmarks.addBookmarkWithToast(
                          booruConfig,
                          post,
                        );
                      },
              )
            else
              KurumiContextMenuTile(
                icon: Symbols.bookmark_remove,
                iconColor: Colors.amber,
                title: context.t.post.detail.remove_from_bookmark,
                enabled: !isBookmarkLoading,
                onTap: isBookmarkLoading
                    ? null
                    : () {
                        ref.bookmarks.removeBookmarkWithToast(
                          BookmarkUniqueId.fromPost(
                            post,
                            booruConfig.booruIdHint,
                          ),
                        );
                      },
              ),
            FavoriteContextMenuTile(
              post: post,
              feedbackContext: feedbackContext,
            ),
            const KurumiContextMenuDivider(),
            if (commentPageBuilder != null && post.hasComment)
              KurumiContextMenuTile(
                icon: Symbols.comment,
                title: context.t.post.action.view_comments,
                onTap: () {
                  goToCommentPage(context, ref, post);
                },
              ),
            if (!loginDetails.hasStrictSFW)
              KurumiContextMenuTile(
                icon: Symbols.open_in_browser,
                title: context.t.post.action.view_in_browser,
                onTap: () {
                  launchExternalUrlString(
                    postLinkGenerator.getLink(post),
                    launcher: ref.read(externalUrlLauncherProvider),
                  );
                },
              ),
            KurumiContextMenuTile(
              icon: Symbols.sell,
              title: context.t.post.action.view_tags,
              onTap: () {
                goToShowTaglistPage(
                  ref,
                  post,
                  auth: booruConfig,
                );
              },
            ),
            const KurumiContextMenuDivider(),
            if (selectionModeController case final controller?)
              KurumiContextMenuTile(
                icon: Symbols.check_box,
                title: context.t.generic.action.select,
                onTap: () {
                  controller.enable(
                    initialSelected: [index],
                  );
                },
              ),
          ],
          child: child,
        );
      },
    );
  }
}
