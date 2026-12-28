// Package imports:
import 'package:kurumi/material.dart';
import 'package:selection_mode/selection_mode.dart';

class DownloadSelectableItem extends StatelessWidget {
  const DownloadSelectableItem({
    required this.index,
    required this.item,
    super.key,
  });

  final int index;
  final Widget item;

  @override
  Widget build(BuildContext context) {
    return SelectableBuilder(
      key: key,
      index: index,
      builder: (context, isSelected) {
        final controller = SelectionMode.of(context);
        final multiSelect = controller.isActive;
        final colorScheme = Theme.of(context).colorScheme;

        // Drawn over the thumbnail rather than beside the tile, so entering
        // selection mode doesn't push the rows sideways.
        return Stack(
          children: [
            item,
            // Over the 60 px thumbnail, which sits 8 px in from the edge.
            Positioned(
              left: 8,
              top: 12,
              width: 60,
              height: 60,
              child: IgnorePointer(
                ignoring: !multiSelect,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: multiSelect ? 1.0 : 0.0,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colorScheme.surface.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                      ),
                      child: Checkbox(
                        value: isSelected,
                        onChanged: (value) {
                          if (value == null) return;
                          controller.toggleItem(index);
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
