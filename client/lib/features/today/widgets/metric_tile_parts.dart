import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

// Icons and text here take no colour of their own: the tile picks one that
// reads on its fill, in light and dark mode alike.

/// Small text of a tile; colourless so it follows the tile.
TextStyle get tileCaption => AppTypography.label.copyWith(
  fontSize: 12,
  fontWeight: AppTypography.regular,
);

// Pieces shared by the alertness and sleep tiles, so both read in the same
// order: header → value + status chip → caption → mini chart → icon lines.

/// Icon + name of the metric, top of the tile.
class TileHeader extends StatelessWidget {
  const TileHeader({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: AppSpacing.xxs),
        Text(label, style: AppTypography.label),
      ],
    );
  }
}

/// Big value with its status chip on the right ("35%" [Thấp]).
class TileValue extends StatelessWidget {
  const TileValue({
    super.key,
    required this.value,
    required this.status,
    required this.statusColor,
  });

  final String value;
  final String status;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.title.copyWith(fontSize: 28, height: 1.1),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: AppTheme.brutalBox(
            color: statusColor,
            borderRadius: AppRadii.pillAll,
            hasShadow: false,
          ),
          child: Text(
            status,
            style: AppTypography.label.copyWith(fontSize: 12),
          ),
        ),
      ],
    );
  }
}

/// Small icon + caption, wrapping when long.
class IconLine extends StatelessWidget {
  const IconLine({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14),
          const SizedBox(width: AppSpacing.xxs),
          Expanded(child: Text(text, style: tileCaption)),
        ],
      ),
    );
  }
}
