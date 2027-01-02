// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:i18n/i18n.dart';

/// How a thumbnail shows its position in the results, if at all.
enum ThumbnailIndexStyle {
  none,
  shade,
  badge;

  factory ThumbnailIndexStyle.parse(dynamic value) => switch (value) {
    'shade' || 1 => shade,
    'badge' || 2 => badge,
    _ => none,
  };

  dynamic toData() => index;

  String localize(BuildContext context) => switch (this) {
    none => context.t.settings.thumbnail_index.none,
    shade => context.t.settings.thumbnail_index.shade,
    badge => context.t.settings.thumbnail_index.badge,
  };
}
