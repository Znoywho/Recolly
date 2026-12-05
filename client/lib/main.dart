import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'app.dart';
import 'core/theme/theme_controller.dart';

// Push for R40: permission, the high-importance channel and foreground display live here;
// AuthController registers the FCM token (POST /devices) after login.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); // reads android/app/google-services.json
  await setUpPush();
  // Read the saved theme first so the app does not flash light on launch.
  final themeController = ThemeController();
  await themeController.load();
  runApp(RecollyApp(themeController: themeController));
}

/// Same id as the server's `android.notification.channel_id` (server/app/service/push.py)
/// and the manifest default; high importance makes reminders pop up (heads-up).
const reminderChannel = AndroidNotificationChannel(
  'reminders',
  'Nhắc nhở',
  description: 'Nhắc đi ngủ và nhắc deadline',
  importance: Importance.high,
);

final localNotifications = FlutterLocalNotificationsPlugin();

/// Asks for notification permission, creates the reminder channel and shows
/// pushes that arrive while the app is open (Android only shows them by itself in the background).
Future<void> setUpPush() async {
  final messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(); // Android 13+ shows the system dialog
  await localNotifications.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
  await localNotifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(reminderChannel);
  FirebaseMessaging.onMessage.listen(showForegroundPush);
}

/// Shows one foreground push as a system notification on the reminder channel.
Future<void> showForegroundPush(RemoteMessage message) async {
  final notification = message.notification;
  if (notification == null) return; // data-only message: nothing to show
  await localNotifications.show(
    id: message.messageId.hashCode,
    title: notification.title,
    body: notification.body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        reminderChannel.id,
        reminderChannel.name,
        channelDescription: reminderChannel.description,
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
  );
}
