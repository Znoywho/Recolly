import 'package:flutter/widgets.dart';

import '../core/theme/app_theme.dart';

/// Gives text and icons below it a color that reads well on [color]: dark on
/// accent fills, light on dark fills. Wrap the child of any box that paints
/// its own background color.
class OnColor extends StatelessWidget {
  const OnColor({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final foreground = AppColors.onColor(color);
    return IconTheme.merge(
      data: IconThemeData(color: foreground),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: foreground),
        child: child,
      ),
    );
  }
}
