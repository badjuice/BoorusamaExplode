// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../configs/types.dart';
import '../providers/theme_previewer_notifier.dart';

class BuiltInColorSelector extends ConsumerWidget {
  const BuiltInColorSelector({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.watch(themePreviewerProvider.notifier);
    final builtinColors = ref.watch(
      themePreviewerProvider.select(
        (value) => value.builtinColors,
      ),
    );
    final currentColors = ref.watch(themePreviewerColorsProvider);
    final colorScheme = ref.watch(themePreviewerSchemeProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final settings in builtinColors)
            if (getSchemeFromPredefined(settings.name) case final cs?)
              _PresetCard(
                name: settings.nickname ?? settings.name,
                scheme: cs,
                selected: settings.name == currentColors.name,
                highlight: colorScheme.primary,
                onTap: () => notifier.updateColors(settings),
              ),
        ],
      ),
    );
  }
}

/// A preset drawn in its own colours: its background, its main colours as
/// dots, and its name, so each can be told apart before it's picked.
class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.name,
    required this.scheme,
    required this.selected,
    required this.highlight,
    required this.onTap,
  });

  final String name;
  final ColorScheme scheme;
  final bool selected;
  final Color highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget dot(Color color) => Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.outline, width: 0.5),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? highlight : scheme.outline,
            width: selected ? 2.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 104,
            height: 72,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    spacing: 4,
                    children: [
                      dot(scheme.primary),
                      dot(scheme.secondary),
                      dot(scheme.tertiary),
                      const Spacer(),
                      if (selected)
                        Icon(Icons.check_circle, size: 16, color: highlight),
                    ],
                  ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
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
