import 'package:flutter/widgets.dart';

import '../core/theme/app_theme.dart';
import 'on_color.dart';

class BrutalBadge extends StatelessWidget {
  const BrutalBadge({
    super.key,
    required this.label,
    this._color,
    this._foregroundColor,
    this.icon,
  });

  final String label;
  final Color? _color;

  /// Defaults to [AppColors.yellow].
  Color get color => _color ?? AppColors.yellow;

  final Color? _foregroundColor;

  /// Defaults to a color that reads well on [color].
  Color get foregroundColor => _foregroundColor ?? AppColors.onColor(color);

  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: AppTheme.brutalBox(
        color: color,
        borderRadius: AppRadii.pillAll,
        hasShadow: false,
      ),
      child: OnColor(
        color: color,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: foregroundColor),
              const SizedBox(width: AppSpacing.xxs),
            ],
            Text(
              label,
              style: AppTypography.label.copyWith(color: foregroundColor),
            ),
          ],
        ),
      ),
    );
  }
}
