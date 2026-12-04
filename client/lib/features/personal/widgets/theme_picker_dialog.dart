import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../widgets/on_color.dart';

// Figma: "Giao diện" 412:1173. Lets the user pick light, dark or system theme.
class ThemePickerDialog extends StatelessWidget {
  const ThemePickerDialog({super.key});

  static Future<void> show(BuildContext context) => showDialog<void>(
    context: context,
    barrierColor: AppColors.scrim.withValues(alpha: 0.45),
    builder: (_) => const ThemePickerDialog(),
  );

  static String labelOf(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'Sáng',
    ThemeMode.dark => 'Tối',
    ThemeMode.system => 'Theo hệ thống',
  };

  @override
  Widget build(BuildContext context) {
    final controller = ThemeScope.of(context);
    final mode = controller.mode;
    void select(ThemeMode value) => controller.setMode(value);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: AppTheme.brutalBox(color: AppColors.cream),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Giao diện', style: AppTypography.title),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _CloseButton(onPressed: () => Navigator.of(context).pop()),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Chọn giao diện bạn muốn sử dụng.',
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _ThemeOption(
                      mode: ThemeMode.light,
                      selected: mode,
                      onSelected: select,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _ThemeOption(
                      mode: ThemeMode.dark,
                      selected: mode,
                      onSelected: select,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _ThemeOption(
                mode: ThemeMode.system,
                selected: mode,
                onSelected: select,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Giao diện hiện tại: ${labelOf(mode)}',
                style: AppTypography.caption.copyWith(color: AppColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.mode,
    required this.selected,
    required this.onSelected,
  });

  final ThemeMode mode;
  final ThemeMode selected;
  final ValueChanged<ThemeMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = mode == selected;
    final label = ThemePickerDialog.labelOf(mode);
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Giao diện $label',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelected(mode),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: AppTheme.brutalBox(
            color: isSelected ? AppColors.green : AppColors.white,
            borderRadius: AppRadii.pillAll,
            hasShadow: isSelected,
          ),
          child: OnColor(
            color: isSelected ? AppColors.green : AppColors.white,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body,
            ),
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Đóng',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        // 48px tap target around the 32px circle.
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: AppTheme.brutalBox(
                color: AppColors.coral,
                borderRadius: AppRadii.pillAll,
              ),
              child: OnColor(
                color: AppColors.coral,
                child: Text('x', style: AppTypography.label),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
