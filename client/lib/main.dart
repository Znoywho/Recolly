import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/theme/theme_controller.dart';

// FCM for R40: asks permission and logs the token here; AuthController registers it (POST /devices) after login.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); // reads android/app/google-services.json
  await setUpPushForLocalTest();
  // Read the saved theme first so the app does not flash light on launch.
  final themeController = ThemeController();
  await themeController.load();
  runApp(RecollyApp(themeController: themeController));
}

/// Asks for notification permission and prints this device's FCM token to the log.
Future<void> setUpPushForLocalTest() async {
  final messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(); // Android 13+ shows the system dialog
  debugPrint('FCM token: ${await messaging.getToken()}');
  // Android shows no system notification while the app is in the foreground, so log it instead.
  FirebaseMessaging.onMessage.listen(
    (message) => debugPrint(
      'FCM foreground: ${message.notification?.title} | ${message.notification?.body}',
    ),
  );
}
