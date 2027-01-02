// Flutter imports:
import 'package:flutter/foundation.dart' show ValueListenable;

// Package imports:
import 'package:i18n/i18n.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../../foundation/utils/flutter_utils.dart';

class PostListConfigurationHeader extends StatefulWidget {
  const PostListConfigurationHeader({
    required this.hiddenCount,
    required this.postCount,
    this.siteTotal,
    required this.blacklistControls,
    super.key,
    this.trailing,
    this.hasBlacklist = false,
    this.initiallyExpanded = false,
    this.axis = Axis.horizontal,
    this.onExpansionChanged,
  });

  final Widget? trailing;
  final int? hiddenCount;
  final bool hasBlacklist;
  final bool initiallyExpanded;
  final Axis axis;
  final int postCount;

  /// How many posts the site says match, when it says.
  final ValueListenable<int?>? siteTotal;
  final void Function(bool value)? onExpansionChanged;
  final Widget blacklistControls;

  @override
  State<PostListConfigurationHeader> createState() =>
      _PostListConfigurationHeaderState();
}

class _PostListConfigurationHeaderState
    extends State<PostListConfigurationHeader> {
  late var expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final hiddenCount = widget.hiddenCount;

    return Card(
      color: widget.axis == Axis.horizontal && expanded
          ? colorScheme.surface
          : Colors.transparent,
      elevation: widget.axis == Axis.horizontal && expanded ? null : 0,
      shadowColor: widget.axis == Axis.horizontal && expanded
          ? null
          : Colors.transparent,
      child: Theme(
        data: Kurumi.themeOf(context).copyWith(
          dividerColor: Colors.transparent,
          listTileTheme: ListTileTheme.of(context).copyWith(
            contentPadding: EdgeInsets.zero,
            horizontalTitleGap: 0,
            minVerticalPadding: 0,
            visualDensity: const ShrinkVisualDensity(),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        child: widget.hasBlacklist
            ? ExpansionTile(
                initiallyExpanded: expanded,
                leading: !expanded
                    ? const Icon(Symbols.keyboard_arrow_right)
                    : const Icon(Symbols.keyboard_arrow_down),
                controlAffinity: ListTileControlAffinity.leading,
                onExpansionChanged: (value) => {
                  setState(() {
                    expanded = value;
                    widget.onExpansionChanged?.call(value);
                  }),
                },
                title: LayoutBuilder(
                  builder: (context, constraints) {
                    return Row(
                      children: [
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            context.t.blacklisted_tags.blacklisted_header_title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (constraints.maxWidth > 250)
                          const SizedBox(width: 8),
                        if (hiddenCount != null)
                          if (hiddenCount > 0)
                            if (constraints.maxWidth > 250)
                              KurumiMaterialChip(
                                padding: EdgeInsets.zero,
                                visualDensity: const ShrinkVisualDensity(),
                                backgroundColor: colorScheme.primary,
                                label: Text(
                                  context.t.posts.hidden_count(
                                    hidden: hiddenCount,
                                    total: widget.postCount,
                                  ),
                                  style: TextStyle(
                                    color: colorScheme.onPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                        const Spacer(),
                        FittedBox(
                          child: widget.trailing,
                        ),
                        const SizedBox(width: 4),
                      ],
                    );
                  },
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  widget.blacklistControls,
                ],
              )
            : ListTile(
                minVerticalPadding: 0,
                contentPadding: EdgeInsets.zero,
                title: Row(
                  children: [
                    if (widget.axis == Axis.horizontal)
                      Flexible(
                        child: _PostCountText(
                          loaded: widget.postCount,
                          siteTotal: widget.siteTotal,
                        ),
                      ),
                    const Spacer(),
                    FittedBox(
                      child: widget.trailing,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _PostCountText extends StatelessWidget {
  const _PostCountText({required this.loaded, required this.siteTotal});

  final int loaded;
  final ValueListenable<int?>? siteTotal;

  @override
  Widget build(BuildContext context) {
    Widget text(int? total) {
      final format = NumberFormat.decimalPattern();

      return Text(
        switch (total) {
          final t? when t > loaded => context.t.posts.loaded_of_total(
            loaded: format.format(loaded),
            total: format.format(t),
          ),
          _ => context.t.posts.counter(n: loaded),
        },
        style: Kurumi.themeOf(context).textTheme.titleLarge,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return switch (siteTotal) {
      final listenable? => ValueListenableBuilder(
        valueListenable: listenable,
        builder: (context, total, _) => text(total),
      ),
      null => text(null),
    };
  }
}
