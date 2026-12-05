import 'package:dio/dio.dart';

class PlaceResult {
  const PlaceResult({required this.title, required this.subtitle, required this.latitude, required this.longitude, this.kind});
  final String title;
  final String subtitle;
  final double latitude;
  final double longitude;

  /// 'school', 'hotel', 'shop', 'transport', 'health', 'food', 'place'...
  final String? kind;

  String get label => subtitle.isEmpty ? title : '$title, $subtitle';
}

/// Place search (schools, landmarks, streets, areas) using OpenStreetMap data via Photon,
/// a free keyless geocoder. Results are biased towards the current map position.
/// Photon's public server is for light, fair use: debounce typing (the picker waits 450 ms).
/// For production traffic switch to a paid geocoder (MapTiler, Geoapify, LocationIQ...).
class PlaceSearchService {
  PlaceSearchService()
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
          headers: const {'User-Agent': 'HamroSpace/0.1 (mobile app)'},
        ));

  final Dio _dio;

  Future<List<PlaceResult>> search(String query, {double? nearLat, double? nearLng}) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        'https://photon.komoot.io/api/',
        queryParameters: {
          'q': q,
          'limit': 8,
          'lang': 'en',
          if (nearLat != null) 'lat': nearLat,
          if (nearLng != null) 'lon': nearLng,
        },
      );
      final features = res.data?['features'];
      if (features is! List) return const [];
      final out = <PlaceResult>[];
      for (final f in features) {
        if (f is! Map) continue;
        final coords = (f['geometry'] as Map?)?['coordinates'];
        final props = (f['properties'] as Map?) ?? const {};
        if (coords is! List || coords.length < 2) continue;
        final lng = (coords[0] as num).toDouble();
        final lat = (coords[1] as num).toDouble();

        String? s(String k) {
          final v = props[k];
          return v is String && v.trim().isNotEmpty ? v.trim() : null;
        }

        final title = s('name') ?? [s('housenumber'), s('street')].whereType<String>().join(' ');
        if (title.isEmpty) continue;
        final parts = <String>[];
        for (final p in [s('street') != title ? s('street') : null, s('district') ?? s('locality'), s('city') ?? s('county'), s('state'), s('country')]) {
          if (p != null && p != title && !parts.contains(p)) parts.add(p);
        }
        out.add(PlaceResult(
          title: title,
          subtitle: parts.join(', '),
          latitude: lat,
          longitude: lng,
          kind: _kind(s('osm_key'), s('osm_value')),
        ));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  static String _kind(String? key, String? value) {
    final v = value ?? '';
    if (const ['school', 'college', 'university', 'kindergarten'].contains(v)) return 'school';
    if (key == 'tourism' || v == 'hotel' || v == 'guest_house') return 'hotel';
    if (key == 'shop' || v == 'marketplace' || v == 'mall') return 'shop';
    if (key == 'railway' || v == 'bus_station' || v == 'bus_stop' || key == 'aeroway') return 'transport';
    if (const ['hospital', 'clinic', 'pharmacy', 'doctors'].contains(v)) return 'health';
    if (const ['restaurant', 'cafe', 'fast_food'].contains(v)) return 'food';
    if (v == 'place_of_worship') return 'worship';
    return 'place';
  }
}
