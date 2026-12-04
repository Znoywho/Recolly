import 'dart:ui' show Brightness, Color;

/// One full set of app colors. [AppColors] reads from the active palette, so
/// switching palettes recolors every screen.
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.cream,
    required this.teal,
    required this.green,
    required this.coral,
    required this.yellow,
    required this.white,
    required this.ink,
    required this.inkMuted,
    required this.slate,
    required this.deepSlate,
    required this.disabled,
    required this.skeleton,
    required this.danger,
    required this.lightSlate,
    required this.chartBar,
    required this.scrim,
    required this.outline,
    required this.onDark,
  });

  final Brightness brightness;

  /// Page background.
  final Color cream;
  final Color teal;
  final Color green;
  final Color coral;
  final Color yellow;

  /// Card / surface color.
  final Color white;

  /// Text, borders and hard shadows.
  final Color ink;

  final Color inkMuted;
  final Color slate;
  final Color deepSlate;
  final Color disabled;
  final Color skeleton;
  final Color danger;
  final Color lightSlate;
  final Color chartBar;

  /// Dims the page behind dialogs and sheets. Stays dark in both modes.
  final Color scrim;

  /// Borders, dividers and hard shadows. Same as [ink] in light mode; a
  /// dark warm brown in dark mode so outlines stay soft on dark surfaces.
  final Color outline;

  /// Text and icons on dark fills (slate, and dark-mode surfaces).
  final Color onDark;

  /// Text and icons on light fills: accents and light-mode surfaces.
  static const Color onLight = Color(0xFF111111);

  bool get isDark => brightness == Brightness.dark;

  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    cream: Color(0xFFEFEBE0),
    teal: Color(0xFF9CC5C5),
    green: Color(0xFFB0D980),
    coral: Color(0xFFF0847A),
    yellow: Color(0xFFF4D35E),
    white: Color(0xFFFFFFFF),
    ink: Color(0xFF111111),
    inkMuted: Color(0xFF5C5A55),
    slate: Color(0xFF4E6A75),
    deepSlate: Color(0xFF435C65),
    disabled: Color(0xFFD9D5CA),
    skeleton: Color(0xFFE5DFD2),
    danger: Color(0xFFCC0000),
    lightSlate: Color(0xFFC7CCD9),
    chartBar: Color(0xFFE88B73),
    scrim: Color(0xFF111111),
    outline: Color(0xFF111111),
    onDark: Color(0xFFFFFFFF),
  );

  /// Dark slate surfaces; accents keep their light-mode colors so text on
  /// them stays dark.
  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    cream: Color(0xFF1D2329),
    teal: Color(0xFF9CC5C5),
    green: Color(0xFFB0D980),
    coral: Color(0xFFF0847A),
    yellow: Color(0xFFF4D35E),
    white: Color(0xFF283339),
    ink: Color(0xFFE6E4DF),
    inkMuted: Color(0xFF9AA3A6),
    slate: Color(0xFF4E6A75),
    deepSlate: Color(0xFF435C65),
    disabled: Color(0xFF3A464C),
    skeleton: Color(0xFF303B42),
    danger: Color(0xFFD92D2D),
    lightSlate: Color(0xFF455C64),
    chartBar: Color(0xFFE88B73),
    scrim: Color(0xFF000000),
    outline: Color(0xFF0C1216),
    onDark: Color(0xFFE6E4DF),
  );
}
