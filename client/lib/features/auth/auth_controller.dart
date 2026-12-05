import 'dart:async';
import 'dart:convert';

import 'package:client/data/data.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'google_auth.dart';

enum AuthStatus { loading, loggedOut, loggedIn }

const googleScopes = [
  'openid',
  'email',
  'profile',
  'https://www.googleapis.com/auth/calendar.events',
];

class AuthController extends ChangeNotifier {
  AuthController(this.repos, {this.pushToken = firebasePushToken});

  final AppRepositories repos;

  /// Reads this phone's FCM token; tests pass a fake so they run without Firebase.
  final Future<String?> Function() pushToken;
  StreamSubscription<String>? _tokenRefresh;

  // shortcut: getToken/onTokenRefresh are deprecated in firebase_messaging 17 for register()/onRegistered,
  // which give a Firebase Installation ID; switch once server/app/service/push.py can send to an FID.
  /// This phone's FCM token from Firebase (null if push is unavailable).
  static Future<String?> firebasePushToken() =>
      FirebaseMessaging.instance.getToken();

  final storage = const FlutterSecureStorage();
  static const tokenKey = 'auth_tokens';

  AuthStatus status = AuthStatus.loading;
  User? user;
  bool isNewUser = false;
  bool busy = false;
  String? error;

  /// Set by [AuthGate]: takes the user back to login when the session
  /// expires while they are using the app.
  VoidCallback? onSessionExpired;

  // Called once when the app opens: check saved login.
  Future<void> start() async {
    // Every token change (sign-in, refresh rotation, logout) goes to disk,
    // otherwise the next launch would use a refresh token already rotated.
    repos.tokenStore.onChanged = persistTokens;
    repos.tokenStore.onExpired = expireSession;
    try {
      final saved = await storage.read(key: tokenKey);
      if (saved == null) {
        status = AuthStatus.loggedOut;
      } else {
        repos.tokenStore.save(AuthTokens.fromJson(jsonDecode(saved)));
        // ApiClient refreshes an expired access token by itself here.
        user = await repos.user.getMe();
        status = AuthStatus.loggedIn;
        unawaited(registerPushDevice());
      }
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        // Refresh token expired or revoked -> log in again
        await clear();
        status = AuthStatus.loggedOut;
      } else {
        // Offline or server down: keep the login, screens show retry.
        status = AuthStatus.loggedIn;
      }
    } catch (e) {
      // Broken saved data -> log in again
      await clear();
      status = AuthStatus.loggedOut;
    }
    notifyListeners();
  }

  // The server rejected the refresh token mid-session: back to login.
  // During start() the 401 branch already shows login, so skip it there.
  void expireSession() {
    if (status != AuthStatus.loggedIn) return;
    status = AuthStatus.loggedOut;
    user = null;
    onSessionExpired?.call();
  }

  // Writes the current tokens to secure storage (null = delete).
  Future<void> persistTokens(AuthTokens? tokens) async {
    if (tokens == null) {
      await storage.delete(key: tokenKey);
    } else {
      await storage.write(key: tokenKey, value: jsonEncode(tokens.toJson()));
    }
  }

  Future<String?> getGoogleCode() async {
    if (ApiConfig.useMock) return 'mock-server-auth-code';
    await ensureGoogleReady();
    final account = await GoogleSignIn.instance.authenticate(
      scopeHint: googleScopes,
    );
    final auth = await account.authorizationClient.authorizeServer(
      googleScopes,
    );
    return auth?.serverAuthCode;
  }

  Future<void> signIn() async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();

    try {
      final code = await getGoogleCode();
      if (code == null) {
        error = 'Bạn chưa cấp quyền Google Calendar';
      } else {
        final session = await repos.auth.signInWithGoogle(code);
        repos.tokenStore.save(session.tokens);
        await persistTokens(session.tokens);
        user = session.user;
        isNewUser = session.isNewUser;
        status = AuthStatus.loggedIn;
        unawaited(registerPushDevice());
      }
    } on GoogleSignInException catch (e) {
      // User closed the Google popup -> no message
      if (e.code != GoogleSignInExceptionCode.canceled) {
        error = 'Đăng nhập Google lỗi, thử lại nhé';
      }
    } on ApiException catch (e) {
      error = e.isNetworkError
          ? 'Không kết nối được server'
          : 'Đăng nhập thất bại, thử lại sau';
    } catch (e) {
      error = 'Đăng nhập thất bại, thử lại sau';
    }

    busy = false;
    notifyListeners();
  }

  // Tells the server where to send reminders (R40), again whenever Firebase
  // rotates the token. Best effort: a failure only means no push on this phone.
  Future<void> registerPushDevice() async {
    try {
      final token = await pushToken();
      if (token != null) await repos.reminders.registerDevice(token);
      _tokenRefresh ??= FirebaseMessaging.instance.onTokenRefresh.listen(
        (newToken) => repos.reminders
            .registerDevice(newToken)
            .catchError(
              (Object e) => debugPrint('Push re-register failed: $e'),
            ),
      );
    } catch (e) {
      debugPrint('Push registration skipped: $e');
    }
  }

  // Stops reminders to this phone; must run while the session is still valid.
  Future<void> unregisterPushDevice() async {
    await _tokenRefresh?.cancel();
    _tokenRefresh = null;
    try {
      final token = await pushToken();
      if (token != null) await repos.reminders.unregisterDevice(token);
    } catch (e) {
      debugPrint('Push unregistration skipped: $e');
    }
  }

  Future<void> signOut() async {
    // Bounded: a slow Firebase or network must not freeze the logout button;
    // a token left behind moves to the next user who logs in on this phone.
    await unregisterPushDevice().timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    try {
      await repos.auth.logout();
      if (!ApiConfig.useMock) await GoogleSignIn.instance.signOut();
    } catch (_) {
      // still log out on this phone
    }
    await clear();
    user = null;
    status = AuthStatus.loggedOut;
    notifyListeners();
  }

  Future<void> clear() async {
    repos.tokenStore.clear();
    await storage.delete(key: tokenKey);
  }
}
