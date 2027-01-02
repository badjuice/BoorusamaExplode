// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../core/comments/widgets.dart';
import '../../../core/comments/types.dart';
import '../../../core/configs/config/providers.dart';
import '../../../core/configs/config/types.dart';
import '../gelbooru_v2_provider.dart';
import 'providers.dart';
import 'types.dart';
import 'vote_notifier.dart';

class GelbooruV2CommentPage extends ConsumerWidget {
  const GelbooruV2CommentPage({
    required this.postId,
    required this.useAppBar,
    super.key,
  });

  final int postId;
  final bool useAppBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watchConfigAuth;
    final commentsCapabilities = ref
        .watch(gelbooruV2Provider)
        .getCapabilitiesForSite(config.url)
        ?.comments;
    final hasPagination = switch (commentsCapabilities?.paginationType) {
      'page' || 'offset' || 'cursor' => true,
      _ => false,
    };
    final sorting = commentsCapabilities?.sorting;
    final sortOrders = {
      for (final order in CommentSortOrder.values)
        if (sorting?.values.containsKey(order.name) ?? false) order,
    };
    final initialSortOrder = CommentSortOrder.values.firstWhere(
      (order) => order.name == sorting?.defaultOrder,
      orElse: () => CommentSortOrder.newest,
    );

    return CommentPageScaffold(
      postId: postId,
      useAppBar: useAppBar,
      singlePage: !hasPagination,
      sortOrders: sortOrders,
      initialSortOrder: initialSortOrder,
      commentItemBuilder: (context, comment) => switch (comment) {
        final GelbooruV2Comment comment => GelbooruV2CommentItem(
          comment: comment,
          config: config,
        ),
        _ => CommentItem(comment: comment, config: config),
      },
    );
  }
}

class GelbooruV2CommentItem extends ConsumerWidget {
  const GelbooruV2CommentItem({
    required this.comment,
    required this.config,
    super.key,
  });

  final GelbooruV2Comment comment;
  final BooruConfigAuth config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postId = comment.postId;
    final validPostId = postId != null && postId > 0 ? postId : null;
    final voteParams = (
      config: config,
      postId: validPostId ?? 0,
      commentId: comment.id,
      initialScore: comment.score,
    );
    final voteState = ref.watch(gelbooruV2CommentVoteProvider(voteParams));
    final showUpvote =
        validPostId != null &&
        ref.watch(gelbooruV2SupportsCommentUpvoteProvider(config));
    final upvoteLabel = context.t.post.action.upvote;
    final showFooter = voteState.score != null || showUpvote;

    Future<void> upvote() async {
      try {
        final result = await ref
            .read(gelbooruV2CommentVoteProvider(voteParams).notifier)
            .upvote();
        if (!context.mounted || result == null) return;

        switch (result) {
          case CommentUpvoteResult.voted:
            Kurumi.showSuccessToast(context, context.t.comment.vote.success);
          case CommentUpvoteResult.alreadyVoted:
            Kurumi.showSuccessToast(
              context,
              context.t.comment.vote.already_voted,
            );
          case CommentUpvoteResult.loginRequired:
            Kurumi.showErrorToast(
              context,
              context.t.post.detail.login_required_notice,
            );
        }
      } catch (_) {
        if (context.mounted) {
          Kurumi.showErrorToast(context, context.t.generic.errors.unknown);
        }
      }
    }

    return CommentItem(
      comment: comment,
      config: config,
      footerBuilder: showFooter
          ? (_) => _ScorePill(
              score: voteState.score,
              submitting: voteState.isSubmitting,
              label: upvoteLabel,
              onUpvote: showUpvote && !voteState.isSubmitting ? upvote : null,
            )
          : null,
    );
  }
}

/// The comment's score in a small rounded pill, green when positive and red
/// when negative, with the upvote arrow in front when voting works.
class _ScorePill extends StatelessWidget {
  const _ScorePill({
    required this.score,
    required this.submitting,
    required this.label,
    required this.onUpvote,
  });

  final int? score;
  final bool submitting;
  final String label;
  final VoidCallback? onUpvote;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final color = switch (score) {
      final s? when s > 0 => Colors.green.shade400,
      final s? when s < 0 => Colors.red.shade400,
      _ => colorScheme.hintColor,
    };

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: colorScheme.surfaceContainerHighest,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onUpvote,
          child: Semantics(
            button: onUpvote != null,
            label: label,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  SizedBox.square(
                    dimension: 16,
                    child: submitting
                        ? const CircularProgressIndicator.adaptive(
                            strokeWidth: 2,
                          )
                        : Icon(
                            Symbols.arrow_upward_alt,
                            size: 16,
                            color: onUpvote != null
                                ? color
                                : colorScheme.hintColor,
                          ),
                  ),
                  Text(
                    score?.toString() ?? '0',
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
