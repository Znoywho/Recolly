import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'brutal_icon_button.dart';
import 'on_color.dart';

class BrutalIconTile extends StatelessWidget {
  const BrutalIconTile({
    super.key,
    required this.icon,
    this._color,
    this.size = 56,
    this.iconSize = 28,
    this.shape = BrutalButtonShape.circle,
    this.hasShadow = true,
  });

  final IconData icon;
  final Color? _color;

  /// Defaults to [AppColors.teal].
  Color get color => _color ?? AppColors.teal;

  final double size;
  final double iconSize;
  final BrutalButtonShape shape;
  final bool hasShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: AppTheme.brutalBox(
        color: color,
        borderRadius: shape == BrutalButtonShape.circle
            ? AppRadii.pillAll
            : AppRadii.inputAll,
        hasShadow: hasShadow,
      ),
      child: OnColor(
        color: color,
        child: Icon(icon, size: iconSize, color: AppColors.onColor(color)),
      ),
    );
  }
}
