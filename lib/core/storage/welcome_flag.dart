import 'package:shared_preferences/shared_preferences.dart';

/// The welcome / sign-up pitch is only shown on the very first launch.
/// After that guests go straight to the public listings.
class WelcomeFlag {
  const WelcomeFlag._();
  static const _key = 'welcome_seen';

  static bool isSeen(SharedPreferences prefs) => prefs.getBool(_key) ?? false;
  static Future<void> markSeen(SharedPreferences prefs) => prefs.setBool(_key, true);
}
