import 'package:flutter/widgets.dart';

import '../core/theme/app_theme.dart';
import 'on_color.dart';

class BrutalProgressBar extends StatelessWidget {
  const BrutalProgressBar({
    super.key,
    required this.value,
    this._fillColor,
    this._trackColor,
    this.height = 16,
  });

  final double value;
  final Color? _fillColor;

  /// Defaults to [AppColors.ink].
  Color get fillColor => _fillColor ?? AppColors.ink;

  final Color? _trackColor;

  /// Defaults to [AppColors.white].
  Color get trackColor => _trackColor ?? AppColors.white;

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: AppTheme.brutalBox(
        color: trackColor,
        borderRadius: AppRadii.pillAll,
        hasShadow: false,
      ),
      child: OnColor(
        color: trackColor,
        child: ClipRRect(
          borderRadius: AppRadii.pillAll,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: ColoredBox(color: fillColor),
            ),
          ),
        ),
      ),
    );
  }
}
