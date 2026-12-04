import 'package:flutter/widgets.dart';

import '../core/theme/app_theme.dart';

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

  /// Defaults to [AppColors.ink].
  Color get foregroundColor => _foregroundColor ?? AppColors.ink;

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
    );
  }
}
