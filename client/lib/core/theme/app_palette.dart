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
  );

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    cream: Color(0xFF1B2B2C),
    teal: Color(0xFF6BA3A3),
    green: Color(0xFF8AB858),
    coral: Color(0xFFD9655B),
    yellow: Color(0xFFDFBA3B),
    white: Color(0xFF253A3B),
    ink: Color(0xFFF5F2EB),
    inkMuted: Color(0xFFA8A49C),
    slate: Color(0xFF6E92A0),
    deepSlate: Color(0xFF2B3B41),
    disabled: Color(0xFF34494A),
    skeleton: Color(0xFF2B4041),
    danger: Color(0xFFFF4D4D),
    lightSlate: Color(0xFF474D5C),
    chartBar: Color(0xFFD6735A),
    scrim: Color(0xFF0B1414),
    outline: Color(0xFF5C4535),
  );
}
