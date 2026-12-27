// Flutter imports:
import 'package:flutter/painting.dart';

/// Colour pairs for the video seek bar: loaded parts and the played line.
/// Each pair keeps both colours apart from each other and readable over
/// dark and bright video.
enum SeekBarColors {
  tealPurple(loaded: Color(0xFF80CBC4), played: Color(0xFF7C4DFF)),
  amberBlue(loaded: Color(0xFFFFD54F), played: Color(0xFF2979FF)),
  greyRed(loaded: Color(0xFFBDBDBD), played: Color(0xFFFF1744)),
  limeMagenta(loaded: Color(0xFFC6FF00), played: Color(0xFFD500F9)),
  skyOrange(loaded: Color(0xFF81D4FA), played: Color(0xFFFF6D00));

  const SeekBarColors({required this.loaded, required this.played});

  factory SeekBarColors.parse(dynamic value) => switch (value) {
    final String name => values.asNameMap()[name] ?? defaultValue,
    final int i when i >= 0 && i < values.length => values[i],
    _ => defaultValue,
  };

  static const SeekBarColors defaultValue = tealPurple;

  final Color loaded;
  final Color played;

  dynamic toData() => name;
}
