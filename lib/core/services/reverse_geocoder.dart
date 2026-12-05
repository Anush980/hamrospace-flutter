import 'package:dio/dio.dart';

/// Turns a map pin into a readable address using OpenStreetMap's Nominatim.
/// Light, user-triggered use only (Nominatim's usage policy forbids bulk requests).
class ReverseGeocoder {
  ReverseGeocoder()
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
          headers: const {'User-Agent': 'HamroSpace/0.1 (mobile app)', 'Accept-Language': 'en'},
        ));

  final Dio _dio;

  Future<String?> addressFor(double latitude, double longitude) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {'format': 'jsonv2', 'lat': latitude, 'lon': longitude, 'zoom': 18},
      );
      final name = res.data?['display_name'];
      return name is String && name.isNotEmpty ? name : null;
    } catch (_) {
      return null;
    }
  }
}
