import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Small pill with a border and hard shadow for filters and form choices.
class TodoChip extends StatelessWidget {
  const TodoChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.selectedColor = AppColors.teal,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xxs),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: AppTheme.brutalBox(
        color: selected ? selectedColor : AppColors.white,
        borderRadius: AppRadii.pillAll,
      ),
      child: Text(
        label,
        style: AppTypography.label.copyWith(fontWeight: AppTypography.semiBold),
      ),
    ),
  );
}
