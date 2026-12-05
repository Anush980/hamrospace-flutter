import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/app.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/services/local_notification_service.dart';
import 'package:hamrospace/core/services/push_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await SharedPreferences.getInstance();
  final localNotifications = LocalNotificationService();
  await localNotifications.init();

  // FCM push (works when Firebase is configured). Safe no-op otherwise.
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (_) {}

  runApp(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      localNotificationServiceProvider.overrideWithValue(localNotifications),
    ],
    child: const HamroSpaceApp(),
  ));
}
