import 'package:material_ui/material_ui.dart';

import 'color_tokens.dart';
import 'grayscale_shades.dart';

/// Additional palettes shipped with the app.
///
/// These are compatibility palettes: moving them into Kurumi centralizes the
/// actual visual values while the application remains responsible for how
/// users select and persist them.
abstract final class KurumiPresetColorSchemes {
  static const danbooruDark = ColorScheme(
    brightness: Brightness.dark,
    secondaryContainer: Color(0xff2c2c3e),
    onSecondaryContainer: Colors.white,
    onTertiaryContainer: Colors.white,
    surfaceContainerLowest: Color.fromARGB(255, 19, 19, 27),
    surfaceContainerLow: Color.fromARGB(255, 34, 36, 51),
    surfaceContainer: Color.fromARGB(255, 46, 47, 66),
    surfaceContainerHigh: Color.fromARGB(255, 53, 54, 73),
    surfaceContainerHighest: Color.fromARGB(255, 61, 62, 82),
    primary: Color(0xff019ae6),
    onPrimary: Colors.white,
    secondary: Color(0xff019ae6),
    onSecondary: Colors.white,
    error: Color(0xffc10105),
    onError: KurumiColorTokens.onErrorDark,
    surface: Color(0xff1f1e2d),
    onSurface: Colors.white,
    outline: KurumiGreyscaleShades.gray160,
    outlineVariant: KurumiGreyscaleShades.gray60,
  );

  static const danbooruLight = ColorScheme(
    brightness: Brightness.light,
    secondaryContainer: Color(0xfff2f6fe),
    onSecondaryContainer: Colors.black,
    onTertiaryContainer: Colors.black,
    surfaceContainerLowest: Color(0xfffafbfe),
    surfaceContainerLow: Color(0xfff6f8fd),
    surfaceContainer: Color(0xfff2f6fe),
    surfaceContainerHigh: Color(0xffe4ebf6),
    surfaceContainerHighest: Color(0xffd5dfee),
    primary: Color(0xff0174f9),
    onPrimary: Colors.white,
    secondary: Color(0xff0174f9),
    onSecondary: Colors.white,
    error: Color(0xffec2525),
    onError: Colors.black,
    surface: Color(0xfffefeff),
    onSurface: Colors.black,
    outline: KurumiGreyscaleShades.gray110,
    outlineVariant: KurumiGreyscaleShades.gray60,
  );

  static const green = ColorScheme(
    brightness: Brightness.light,
    secondaryContainer: Color(0xff93c292),
    onSecondaryContainer: Colors.black,
    onTertiaryContainer: Colors.black,
    surfaceContainerLowest: Color.fromARGB(255, 185, 245, 184),
    surfaceContainerLow: Color.fromARGB(255, 181, 235, 181),
    surfaceContainer: Color.fromARGB(255, 165, 219, 164),
    surfaceContainerHigh: Color.fromARGB(255, 158, 207, 157),
    surfaceContainerHighest: Color.fromARGB(255, 151, 200, 150),
    primary: Color(0xff000198),
    onPrimary: Colors.white,
    secondary: Color(0xff000198),
    onSecondary: Colors.white,
    error: Color(0xffff0101),
    onError: KurumiColorTokens.onErrorDark,
    surface: Color(0xffa9e4a4),
    onSurface: Colors.black,
    outline: KurumiGreyscaleShades.gray110,
    outlineVariant: KurumiGreyscaleShades.gray60,
  );

  static const darkGreen = ColorScheme(
    brightness: Brightness.dark,
    secondaryContainer: Color(0xff505b51),
    onSecondaryContainer: Color(0xffc0c1c1),
    onTertiaryContainer: Color(0xff93b393),
    surfaceContainerLowest: Color.fromARGB(255, 44, 51, 42),
    surfaceContainerLow: Color.fromARGB(255, 50, 57, 49),
    surfaceContainer: Color.fromARGB(255, 56, 66, 55),
    surfaceContainerHigh: Color.fromARGB(255, 62, 71, 58),
    surfaceContainerHighest: Color.fromARGB(255, 68, 79, 66),
    primary: Color(0xffa9d6a9),
    onPrimary: Color(0xff313b30),
    secondary: Color(0xffa9d6a9),
    onSecondary: Color(0xff313b30),
    error: Color(0xffe36d5e),
    onError: KurumiColorTokens.onErrorDark,
    surface: Color.fromARGB(255, 38, 44, 37),
    onSurface: Color(0xffc0c1c1),
    outline: Color(0xffb1e0b1),
    outlineVariant: Color.fromARGB(255, 91, 104, 92),
  );

  static const coralPink = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xffef8987),
    onPrimary: Colors.white,
    secondary: Color(0xffef8987),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xff2c1f1e),
    onSecondaryContainer: Colors.white,
    surfaceContainerLowest: KurumiGreyscaleShades.gray12,
    surfaceContainerLow: KurumiGreyscaleShades.gray32,
    surfaceContainer: KurumiGreyscaleShades.gray46,
    surfaceContainerHigh: KurumiGreyscaleShades.gray50,
    surfaceContainerHighest: KurumiGreyscaleShades.gray54,
    onTertiaryContainer: Colors.white,
    error: Color(0xffc10105),
    onError: KurumiColorTokens.onErrorDark,
    surface: Color(0xff232322),
    onSurface: Colors.white,
    outline: KurumiGreyscaleShades.gray160,
    outlineVariant: KurumiGreyscaleShades.gray60,
  );

  static const _hackerPrimary = Color(0xff00ff00);
  static const _hackerPrimaryVariant = Color(0xff388e3c);

  static const hacker = ColorScheme(
    brightness: Brightness.dark,
    primary: _hackerPrimary,
    onPrimary: Colors.black,
    secondary: _hackerPrimary,
    onSecondary: Colors.black,
    secondaryContainer: Color(0xff000000),
    onSecondaryContainer: _hackerPrimary,
    surfaceContainerLowest: Color(0xff000000),
    surfaceContainerLow: Color(0xff000000),
    surfaceContainer: Color(0xff000000),
    surfaceContainerHigh: Color(0xff000000),
    surfaceContainerHighest: Color(0xff000000),
    outline: _hackerPrimaryVariant,
    outlineVariant: _hackerPrimaryVariant,
    onTertiaryContainer: _hackerPrimaryVariant,
    error: Color(0xffff0000),
    onError: KurumiColorTokens.onErrorDark,
    surface: Color(0xff000000),
    onSurface: _hackerPrimary,
  );

  static const _cyberpunkPrimary = Color(0xfffcec0c);
  static const _cyberpunkSurface = Color(0xff120c15);
  static const _cyberpunkOnSurface = Color(0xff02d6f1);
  static const _cyberpunkOutline = Color(0xff34736a);
  static const _cyberpunkError = Color(0xffff6159);

  static const cyberpunk = ColorScheme(
    brightness: Brightness.dark,
    primary: _cyberpunkPrimary,
    onPrimary: Colors.black,
    secondary: _cyberpunkPrimary,
    onSecondary: Colors.black,
    secondaryContainer: Color(0xff141824),
    onSecondaryContainer: _cyberpunkOnSurface,
    surfaceContainerLowest: Color(0xff151a27),
    surfaceContainerLow: Color(0xff161b29),
    surfaceContainer: Color(0xff141824),
    surfaceContainerHigh: Color(0xff121623),
    surfaceContainerHighest: Color(0xff0f1320),
    outline: _cyberpunkOutline,
    outlineVariant: _cyberpunkOutline,
    error: _cyberpunkError,
    onError: KurumiColorTokens.onErrorDark,
    surface: _cyberpunkSurface,
    onSurface: _cyberpunkOnSurface,
  );

  static ColorScheme _palette({
    required Brightness brightness,
    required Color primary,
    required Color onPrimary,
    required Color secondary,
    required Color onSecondary,
    required Color tertiary,
    required Color surface,
    required List<Color> containers,
    required Color onSurface,
    required Color onSurfaceVariant,
    required Color outline,
    required Color error,
  }) => ColorScheme(
    brightness: brightness,
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: containers[3],
    onPrimaryContainer: primary,
    secondary: secondary,
    onSecondary: onSecondary,
    secondaryContainer: containers[2],
    onSecondaryContainer: onSurface,
    tertiary: tertiary,
    onTertiary: onPrimary,
    tertiaryContainer: containers[3],
    onTertiaryContainer: tertiary,
    error: error,
    onError: brightness == Brightness.dark
        ? KurumiColorTokens.onErrorDark
        : Colors.white,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: onSurfaceVariant,
    surfaceContainerLowest: containers[0],
    surfaceContainerLow: containers[1],
    surfaceContainer: containers[2],
    surfaceContainerHigh: containers[3],
    surfaceContainerHighest: containers[4],
    outline: outline,
    outlineVariant: outline.withValues(alpha: 0.6),
  );

  static final dracula = _palette(
    brightness: Brightness.dark,
    primary: const Color(0xffbd93f9),
    onPrimary: const Color(0xff282a36),
    secondary: const Color(0xffff79c6),
    onSecondary: const Color(0xff282a36),
    tertiary: const Color(0xff50fa7b),
    surface: const Color(0xff282a36),
    containers: const [
      Color(0xff1e1f29),
      Color(0xff21222c),
      Color(0xff2d2f3d),
      Color(0xff343746),
      Color(0xff44475a),
    ],
    onSurface: const Color(0xfff8f8f2),
    onSurfaceVariant: const Color(0xffbfc3d9),
    outline: const Color(0xff6272a4),
    error: const Color(0xffff5555),
  );

  /// Red and blue, like the suit.
  static final spiderman = _palette(
    brightness: Brightness.dark,
    primary: const Color(0xffe23036),
    onPrimary: Colors.white,
    secondary: const Color(0xff2f6fd6),
    onSecondary: Colors.white,
    tertiary: const Color(0xffc9d6ef),
    surface: const Color(0xff0c1530),
    containers: const [
      Color(0xff08102a),
      Color(0xff0f1a39),
      Color(0xff142046),
      Color(0xff1a2854),
      Color(0xff223262),
    ],
    onSurface: const Color(0xfff2f4fa),
    onSurfaceVariant: const Color(0xffb6c0da),
    outline: const Color(0xff8a2a35),
    error: const Color(0xffff6b6b),
  );

  /// Red cap, blue overalls and yellow buttons on a bright sky.
  static final plumber = _palette(
    brightness: Brightness.light,
    primary: const Color(0xffd7261e),
    onPrimary: Colors.white,
    secondary: const Color(0xff0570c2),
    onSecondary: Colors.white,
    tertiary: const Color(0xff2e9a3e),
    surface: const Color(0xfffff8e6),
    containers: const [
      Color(0xffffffff),
      Color(0xfffff3d1),
      Color(0xffffedbd),
      Color(0xfffde4a3),
      Color(0xfffbd870),
    ],
    onSurface: const Color(0xff2b1b12),
    onSurfaceVariant: const Color(0xff5c4634),
    outline: const Color(0xffc79a2a),
    error: const Color(0xffb3261e),
  );

  /// Glowing cyan lines with orange accents on black.
  static final tron = _palette(
    brightness: Brightness.dark,
    primary: const Color(0xff6fe3ff),
    onPrimary: Colors.black,
    secondary: const Color(0xffff9a1f),
    onSecondary: Colors.black,
    tertiary: const Color(0xffb8f6ff),
    surface: const Color(0xff000000),
    containers: const [
      Color(0xff000000),
      Color(0xff03080c),
      Color(0xff061118),
      Color(0xff0a1a24),
      Color(0xff0e2430),
    ],
    onSurface: const Color(0xffdffaff),
    onSurfaceVariant: const Color(0xff8fc6d4),
    outline: const Color(0xff13708a),
    error: const Color(0xffff5a36),
  );

  static final blackYellow = _palette(
    brightness: Brightness.dark,
    primary: const Color(0xffffd400),
    onPrimary: Colors.black,
    secondary: const Color(0xffffe766),
    onSecondary: Colors.black,
    tertiary: const Color(0xfffff3b0),
    surface: const Color(0xff0a0a0a),
    containers: const [
      Color(0xff000000),
      Color(0xff111111),
      Color(0xff171717),
      Color(0xff1f1f1f),
      Color(0xff292929),
    ],
    onSurface: const Color(0xfff5f5f0),
    onSurfaceVariant: const Color(0xffc9c6b3),
    outline: const Color(0xff7a6a00),
    error: const Color(0xffff5449),
  );

  /// Royal purple and gold.
  static final radicalism = _palette(
    brightness: Brightness.dark,
    primary: const Color(0xffe0b73d),
    onPrimary: const Color(0xff24103f),
    secondary: const Color(0xffa070e8),
    onSecondary: Colors.white,
    tertiary: const Color(0xfff3d78a),
    surface: const Color(0xff1a0b2e),
    containers: const [
      Color(0xff13071f),
      Color(0xff200e38),
      Color(0xff271244),
      Color(0xff301753),
      Color(0xff3b1e64),
    ],
    onSurface: const Color(0xfff6efff),
    onSurfaceVariant: const Color(0xffcdbbe8),
    outline: const Color(0xff8a6a2a),
    error: const Color(0xffff6b6b),
  );
}
