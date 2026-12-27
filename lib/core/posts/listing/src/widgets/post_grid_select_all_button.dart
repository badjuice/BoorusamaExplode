// Package imports:
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:selection_mode/selection_mode.dart';

// Project imports:
import '../../../post/types.dart';
import 'post_grid_controller.dart';

/// Turns on selection with every loaded post selected.
class PostGridSelectAllButton extends StatelessWidget {
  const PostGridSelectAllButton({
    required this.postController,
    super.key,
  });

  final PostGridController<Post> postController;

  @override
  Widget build(BuildContext context) {
    final selection = SelectionMode.of(context);

    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) => selection.isActive
          ? const SizedBox.shrink()
          : ValueListenableBuilder(
              valueListenable: postController.itemsNotifier,
              builder: (context, posts, _) => posts.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: context.t.generic.action.select_all,
                      style: IconButton.styleFrom(
                        backgroundColor:
                            context.extendedColorScheme.surfaceContainerOverlay,
                        foregroundColor: context
                            .extendedColorScheme
                            .onSurfaceContainerOverlay,
                      ),
                      icon: const Icon(Symbols.select_all),
                      onPressed: () {
                        selection
                          ..enable()
                          ..selectAll(
                            List.generate(posts.length, (index) => index),
                          );
                      },
                    ),
            ),
    );
  }
}
