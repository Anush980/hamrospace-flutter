import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/features/notification/data/datasources/notification_remote_data_source.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase is initialized by the native side when configured.
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Handles FCM push (real OS push, including closed-app delivery when configured).
/// Safe to call when Firebase is not configured; it will no-op.
class PushNotificationService {
  PushNotificationService(this._api, [Object? _]);

  final ApiClient _api;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      await Firebase.initializeApp();
      _initialized = true;
    } catch (_) {
      // Firebase not configured (missing google-services.json / options). No-op.
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      // Foreground FCM messages are handled by pushDeviceRegistrationProvider
      // in notification_providers.dart so local OS notifications are shown once.
      await _registerCurrentToken();
      messaging.onTokenRefresh.listen((token) => _registerToken(token));
    } catch (_) {
      // Keep app usable even if push setup fails.
    }
  }

  Future<void> _registerCurrentToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await _registerToken(token);
    } catch (_) {}
  }

  Future<void> _registerToken(String token) async {
    try {
      final ds = NotificationRemoteDataSource(_api);
      await ds.registerDeviceToken(
        token: token,
        platform: Platform.isAndroid ? 'ANDROID' : (Platform.isIOS ? 'IOS' : null),
      );
    } catch (_) {
      // Not logged in / backend unavailable / not configured yet.
    }
  }

  /// Call after login so the device token is associated with the logged-in user.
  Future<void> syncTokenAfterAuth() async {
    if (!_initialized) return;
    await _registerCurrentToken();
  }
}
