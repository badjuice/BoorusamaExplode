// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:i18n/i18n.dart';
import 'package:material_symbols_icons/symbols.dart';

enum ImageListType {
  standard,
  masonry,
  classic,
  compactList,
  detailedList,
  squares,
  minimalList;

  factory ImageListType.parse(dynamic value) => switch (value) {
    'standard' || '0' || 0 => standard,
    'masonry' || '1' || 1 => masonry,
    'classic' || '2' || 2 => classic,
    'compactList' || '3' || 3 => compactList,
    'detailedList' || '4' || 4 => detailedList,
    'squares' || '5' || 5 => squares,
    'minimalList' || '6' || 6 => minimalList,
    _ => defaultValue,
  };

  static const ImageListType defaultValue = masonry;

  bool get isList =>
      this == compactList || this == detailedList || this == minimalList;

  /// Grids whose tiles are cropped to one shape.
  bool get isCropped => this == standard || this == squares;

  IconData get icon => switch (this) {
    standard => Symbols.grid_view,
    masonry => Symbols.view_quilt,
    classic => Symbols.photo_library,
    compactList => Symbols.view_list,
    detailedList => Symbols.view_agenda,
    squares => Symbols.grid_on,
    minimalList => Symbols.list,
  };

  String localize(BuildContext context) => switch (this) {
    standard => context.t.settings.image_list.standard,
    masonry => context.t.settings.image_list.masonry,
    classic => context.t.settings.image_list.classic,
    compactList => context.t.settings.image_list.compact_list,
    detailedList => context.t.settings.image_list.detailed_list,
    squares => context.t.settings.image_list.squares,
    minimalList => context.t.settings.image_list.minimal_list,
  };

  dynamic toData() => index;
}
