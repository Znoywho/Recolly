import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read the saved theme first so the app does not flash light on launch.
  final themeController = ThemeController();
  await themeController.load();
  runApp(RecollyApp(themeController: themeController));
}
