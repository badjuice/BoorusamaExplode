// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../configs/config/types.dart';
import '../../post/types.dart';
import '../../../widgets/adaptive_button_row.dart';
import 'common_post_buttons.dart';

class CommonPostPopupMenu extends ConsumerWidget {
  const CommonPostPopupMenu({
    required this.post,
    required this.onStartSlideshow,
    required this.config,
    required this.configViewer,
    super.key,
    this.copy = true,
  });

  final Post post;
  final VoidCallback onStartSlideshow;
  final BooruConfigAuth? config;
  final BooruConfigViewer? configViewer;
  final bool copy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CommonPostButtonsBuilder(
      post: post,
      onStartSlideshow: onStartSlideshow,
      config: config,
      configViewer: configViewer,
      copy: copy,
      builder: (context, buttons) {
        return KurumiPopupMenuButton(
          items: [
            for (final button in buttons)
              KurumiPopupMenuItem(
                icon: switch (button) {
                  ButtonData(:final icon?) => Icon(icon),
                  _ => null,
                },
                title: Text(button.title),
                onTap: () => button.onTap?.call(),
              ),
          ],
        );
      },
    );
  }
}
