import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';

// FCM starting point for R40 (Member 3): only prints the token; registering it (POST /devices) is still to do.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); // reads android/app/google-services.json
  await setUpPushForLocalTest();
  runApp(const RecollyApp());
}

/// Asks for notification permission and prints this device's FCM token to the log.
Future<void> setUpPushForLocalTest() async {
  final messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(); // Android 13+ shows the system dialog
  debugPrint('FCM token: ${await messaging.getToken()}');
  // Android shows no system notification while the app is in the foreground, so log it instead.
  FirebaseMessaging.onMessage.listen(
    (message) => debugPrint('FCM foreground: ${message.notification?.title} | ${message.notification?.body}'),
  );
}
