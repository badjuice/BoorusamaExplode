// Flutter imports:
import 'package:flutter/gestures.dart';

// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../post/types.dart';
import '../../../rating/types.dart';
import '../types/image_list_type.dart';

class PostListRow extends StatefulWidget {
  const PostListRow({
    required this.post,
    required this.thumbnail,
    required this.detailed,
    super.key,
    this.minimal = false,
  });

  final Post post;
  final Widget thumbnail;
  final bool detailed;

  /// A short row: a small thumbnail with the number and tags on one line.
  final bool minimal;

  @override
  State<PostListRow> createState() => _PostListRowState();
}

class _PostListRowState extends State<PostListRow> {
  final _thumbnailKey = GlobalKey();

  // The thumbnail owns tap, selection and hero handling. Taps on the text
  // are replayed on it so the whole row behaves the same.
  static var _syntheticPointer = 1 << 20;

  void _forwardTap() {
    final box = _thumbnailKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached) return;

    final position = box.localToGlobal(box.size.center(Offset.zero));
    final pointer = _syntheticPointer++;

    GestureBinding.instance
      ..handlePointerEvent(
        PointerDownEvent(pointer: pointer, position: position),
      )
      ..handlePointerEvent(
        PointerUpEvent(pointer: pointer, position: position),
      );
  }

  @override
  Widget build(BuildContext context) {
    final size = postListRowHeight(
      widget.minimal
          ? ImageListType.minimalList
          : widget.detailed
          ? ImageListType.detailedList
          : ImageListType.compactList,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _forwardTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            key: _thumbnailKey,
            width: size,
            height: size,
            child: widget.thumbnail,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: size,
              child: widget.minimal
                  ? _MinimalMeta(post: widget.post)
                  : _PostListMeta(
                      post: widget.post,
                      detailed: widget.detailed,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thumbnail size, and so row height, of each list layout.
double postListRowHeight(ImageListType type) => switch (type) {
  ImageListType.detailedList => 140,
  ImageListType.minimalList => 48,
  _ => 84,
};

class _MinimalMeta extends StatelessWidget {
  const _MinimalMeta({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '#${post.id}',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          post.tags.join(' '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }
}

class _PostListMeta extends StatelessWidget {
  const _PostListMeta({
    required this.post,
    required this.detailed,
  });

  final Post post;
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final smallStyle = theme.textTheme.bodySmall?.copyWith(color: muted);

    final artists = post.artistTags ?? const <String>{};
    final characters = post.characterTags ?? const <String>{};
    final copyrights = post.copyrightTags ?? const <String>{};
    final named = {...artists, ...characters, ...copyrights};
    final otherTags = post.tags.where((t) => !named.contains(t)).join(' ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Row(
          spacing: 6,
          children: [
            Text(
              '#${post.id}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (post.rating != Rating.unknown) _RatingBadge(post.rating),
            if (post.isVideo)
              Icon(Symbols.play_circle, size: 16, color: muted, fill: 1),
          ],
        ),
        Wrap(
          spacing: 10,
          children: [
            _Stat(Symbols.thumb_up, '${post.score}', style: smallStyle),
            if (post.width > 0 && post.height > 0)
              _Stat(
                Symbols.aspect_ratio,
                '${post.width.toInt()}×${post.height.toInt()}',
                style: smallStyle,
              ),
            if (post.format.isNotEmpty)
              _Stat(
                Symbols.description,
                post.format.replaceFirst('.', '').toUpperCase(),
                style: smallStyle,
              ),
            if (post.isVideo && post.duration > 0)
              _Stat(
                Symbols.timer,
                _formatDuration(post.duration),
                style: smallStyle,
              ),
          ],
        ),
        if (detailed) ...[
          if (artists.isNotEmpty)
            _TagLine(Symbols.brush, artists, style: smallStyle),
          if (characters.isNotEmpty)
            _TagLine(Symbols.person, characters, style: smallStyle),
          if (copyrights.isNotEmpty)
            _TagLine(Symbols.copyright, copyrights, style: smallStyle),
          if (post.createdAt case final createdAt?)
            _Stat(
              Symbols.schedule,
              _formatDate(createdAt),
              style: smallStyle,
            ),
        ],
        Flexible(
          child: Text(
            detailed ? otherTags : post.tags.join(' '),
            overflow: TextOverflow.ellipsis,
            maxLines: detailed ? 3 : 2,
            style: smallStyle,
          ),
        ),
      ],
    );
  }
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge(this.rating);

  final Rating rating;

  @override
  Widget build(BuildContext context) {
    final color = switch (rating) {
      Rating.explicit => Colors.red,
      Rating.questionable => Colors.orange,
      Rating.sensitive => Colors.amber,
      _ => Colors.green,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        rating.toShortString().toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.text, {this.style});

  final IconData icon;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 3,
      children: [
        Icon(icon, size: 14, color: style?.color),
        Text(text, style: style),
      ],
    );
  }
}

class _TagLine extends StatelessWidget {
  const _TagLine(this.icon, this.tags, {this.style});

  final IconData icon;
  final Set<String> tags;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 3,
      children: [
        Icon(icon, size: 14, color: style?.color),
        Expanded(
          child: Text(
            tags.map((t) => t.replaceAll('_', ' ')).join(', '),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: style?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

String _formatDuration(double seconds) {
  final total = seconds.round();
  final m = total ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');

  return '$m:$s';
}

String _formatDate(DateTime date) {
  String two(int v) => v.toString().padLeft(2, '0');

  return '${date.year}-${two(date.month)}-${two(date.day)}';
}
