import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'on_color.dart';

enum BrutalNavTab {
  today('Hôm nay', Icons.home_outlined),
  calendar('Lịch', Icons.calendar_month_outlined),
  sleep('Giấc ngủ', Icons.bedtime_outlined),
  personal('Cá nhân', Icons.person_outline_rounded);

  const BrutalNavTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

class BrutalBottomNavBar extends StatelessWidget {
  const BrutalBottomNavBar({
    super.key,
    required this.currentTab,
    required this.onTabSelected,
    this.onAddPressed,
  });

  final BrutalNavTab currentTab;
  final ValueChanged<BrutalNavTab> onTabSelected;

  /// Shows a raised "+" button in the middle of the bar when set.
  final VoidCallback? onAddPressed;

  @override
  Widget build(BuildContext context) {
    // Portrait is too narrow for the labels next to the add button, so it
    // shows icons only; landscape has room for the labels.
    final showLabels =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: AppTheme.brutalBox(borderRadius: AppRadii.pillAll),
        child: Row(
          children: [
            for (final tab in BrutalNavTab.values) ...[
              // The add button sits between the 2nd and 3rd tab.
              if (onAddPressed != null && tab.index == 2)
                _AddButton(onPressed: onAddPressed!),
              Expanded(
                child: _NavItem(
                  tab: tab,
                  isSelected: tab == currentTab,
                  showLabel: showLabels,
                  onTap: () => onTabSelected(tab),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.isSelected,
    required this.showLabel,
    required this.onTap,
  });

  final BrutalNavTab tab;
  final bool isSelected;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.symmetric(
            vertical: showLabel ? AppSpacing.xs - 2 : AppSpacing.sm,
          ),
          decoration: AppTheme.brutalBox(
            color: isSelected ? AppColors.teal : AppColors.white,
            borderRadius: AppRadii.pillAll,
            hasBorder: isSelected,
            hasShadow: false,
          ),
          child: OnColor(
            color: isSelected ? AppColors.teal : AppColors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(tab.icon, size: showLabel ? 22 : 26),
                if (showLabel) ...[
                  const SizedBox(height: 2),
                  Text(
                    tab.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Round yellow "+" raised above the bar: the one place to add anything.
class _AddButton extends StatelessWidget {
  const _AddButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Thêm lịch',
      excludeSemantics: true,
      child: GestureDetector(
        // Opaque: the whole slot is tappable, not only the raised circle.
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          // Raised half out of the bar; the bar does not clip, so it shows.
          child: Transform.translate(
            offset: const Offset(0, -20),
            child: Container(
              width: 60,
              height: 60,
              decoration: AppTheme.brutalBox(
                color: AppColors.yellow,
                borderRadius: AppRadii.pillAll,
              ),
              child: OnColor(
                color: AppColors.yellow,
                child: Icon(
                  Icons.add,
                  size: 32,
                  color: AppColors.onColor(AppColors.yellow),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
