import 'package:hamrospace/core/config/app_config.dart';

/// Image URLs from the API may be absolute or server-relative ("/uploads/a.jpg").
/// Relative ones are resolved against the backend host (API_BASE_URL minus "/api").
String resolveMediaUrl(String url) {
  if (url.startsWith('http://') || url.startsWith('https://')) return url;
  final base = AppConfig.apiBaseUrl.replaceFirst(RegExp(r'/api/?$'), '');
  return url.startsWith('/') ? '$base$url' : '$base/$url';
}
