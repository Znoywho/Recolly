import 'package:flutter/material.dart';

import 'app_colors.dart';

// Text styles leave the color unset (except caption) so text takes the
// color of its surface: ink on pages and cards, dark on accent fills (see
// OnColor and AppColors.onColor).

abstract final class AppTypography {
  static const String fontFamily = 'Be Vietnam Pro';

  static const FontWeight regular = FontWeight.w400;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight extraBold = FontWeight.w800;

  static TextStyle get display => TextStyle(
    fontFamily: fontFamily,
    fontSize: 40,
    height: 1.1,
    fontWeight: extraBold,
    letterSpacing: -1,
  );
  static TextStyle get title => TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    height: 1.2,
    fontWeight: extraBold,
    letterSpacing: -0.5,
  );
  static TextStyle get subtitle => TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    height: 1.3,
    fontWeight: extraBold,
  );
  static TextStyle get body => TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    height: 1.45,
    fontWeight: regular,
  );
  static TextStyle get label => TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    height: 1.3,
    fontWeight: semiBold,
  );
  static TextStyle get caption => TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 1.4,
    fontWeight: regular,
    color: AppColors.inkMuted,
  );
  static TextStyle get button => TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    height: 1.2,
    fontWeight: extraBold,
  );

  static TextTheme get textTheme => TextTheme(
    displayLarge: display,
    displayMedium: display,
    displaySmall: title,
    headlineLarge: title,
    headlineMedium: title,
    headlineSmall: subtitle,
    titleLarge: subtitle,
    titleMedium: subtitle,
    titleSmall: label,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: caption,
    labelLarge: button,
    labelMedium: label,
    labelSmall: caption,
  );
}
