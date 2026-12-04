import 'package:flutter/painting.dart';

import 'app_palette.dart';

export 'app_palette.dart';

/// App colors, read from the active [AppPalette].
///
/// These are getters, not constants: the values change when the user switches
/// between light and dark mode (see `ThemeController`). Do not cache them in
/// `const` or `static final` fields.
abstract final class AppColors {
  static AppPalette _palette = AppPalette.light;

  static AppPalette get palette => _palette;

  /// Sets the active palette. Only `ThemeController`/`RecollyApp` and tests
  /// should call this; widgets must be rebuilt afterwards.
  static void use(AppPalette palette) => _palette = palette;

  static Color get cream => _palette.cream;
  static Color get teal => _palette.teal;
  static Color get green => _palette.green;
  static Color get coral => _palette.coral;
  static Color get yellow => _palette.yellow;
  static Color get white => _palette.white;
  static Color get ink => _palette.ink;

  static Color get inkMuted => _palette.inkMuted;
  static Color get slate => _palette.slate;
  static Color get deepSlate => _palette.deepSlate;
  static Color get disabled => _palette.disabled;
  static Color get skeleton => _palette.skeleton;
  static Color get danger => _palette.danger;
  static Color get lightSlate => _palette.lightSlate;
  static Color get chartBar => _palette.chartBar;
  static Color get scrim => _palette.scrim;
  static Color get outline => _palette.outline;

  /// Readable text/icon color on [background]: dark on light fills (accents,
  /// light surfaces), light on dark fills (slate, dark-mode surfaces).
  static Color onColor(Color background) => background.computeLuminance() > 0.3
      ? AppPalette.onLight
      : _palette.onDark;
}
