import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Requests OS notification permission (Android 13+, iOS, etc.).
/// On platforms/versions where it's not required, this resolves as granted.
class NotificationPermissionService {
  const NotificationPermissionService();

  Future<bool> requestIfNeeded() async {
    // Web push permission is handled by browser/Firebase setup; skip here.
    if (kIsWeb) return false;

    final status = await Permission.notification.status;
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied) return false;

    final result = await Permission.notification.request();
    return result.isGranted;
  }

  Future<bool> isGranted() async {
    if (kIsWeb) return false;
    return (await Permission.notification.status).isGranted;
  }
}
