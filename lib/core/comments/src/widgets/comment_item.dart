// Package imports:
import 'package:foundation/foundation.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../configs/config/types.dart';
import '../../../dtext/widgets.dart';
import '../types/comment.dart';

/// A comment with an avatar made from the author's initial, the author and
/// how long ago it was posted on one line (the exact date on long press),
/// the body, and an optional footer such as the score.
class CommentItem extends StatelessWidget {
  const CommentItem({
    required this.comment,
    required this.config,
    this.footerBuilder,
    super.key,
  });

  final Comment comment;
  final BooruConfigAuth config;
  final Widget Function(BuildContext context)? footerBuilder;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final author = (comment.creatorName ?? comment.creatorId?.toString())
        ?.replaceAll('_', ' ');
    final name = switch (author) {
      final a? when a.trim().isNotEmpty => a,
      _ => 'Anonymous',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Avatar(name: name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (comment.createdAt case final createdAt?)
                      Tooltip(
                        message: DateFormat(
                          'MMM d, yyyy hh:mm a',
                        ).format(createdAt.toLocal()),
                        triggerMode: TooltipTriggerMode.longPress,
                        child: Text(
                          createdAt.fuzzify(
                            locale: Localizations.localeOf(context),
                          ),
                          style: TextStyle(
                            color: colorScheme.hintColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                DTextBody(
                  data: comment.body,
                  booruUrl: config.url,
                ),
                if (footerBuilder case final buildFooter?)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: buildFooter(context),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final hue = (name.toLowerCase().codeUnits.fold(0, (a, c) => a * 31 + c) %
            360)
        .toDouble();
    final color = HSLColor.fromAHSL(1, hue, 0.45, 0.42).toColor();
    final initial = name.trim().characters.firstOrNull?.toUpperCase() ?? '?';

    return CircleAvatar(
      radius: 17,
      backgroundColor: color,
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
