import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Caches map tiles on disk so previously viewed areas (and pre-seeded Nepal)
/// load faster and work without a black screen when offline.
///
/// Uses flutter_map's built-in [BuiltInMapCachingProvider] (on-demand cache).
/// Also pre-seeds Nepal overview tiles once in the background (throttled) so the
/// country map is available without waiting for the user to pan everywhere.
class MapTileCacheService {
  MapTileCacheService._();

  static final BuiltInMapCachingProvider instance =
      BuiltInMapCachingProvider.getOrCreateInstance(
    maxCacheSize: 200 * 1024 * 1024, // 200 MB on-disk cap
  );

  /// Nepal bounding box (padded slightly).
  static final nepalBounds = LatLngBounds(
    const LatLng(26.2, 80.0),
    const LatLng(30.6, 88.3),
  );

  static const _seedVersionKey = 'map_nepal_seed_v1_z12';
  static bool _seeding = false;

  /// Pre-download Nepal tiles for z0-maxZoom once (background, throttled).
  /// Safe to call multiple times; it no-ops after first successful seed.
  static Future<void> preseedNepal({int maxZoom = 12}) async {
    if (_seeding || kIsWeb) return;
    _seeding = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_seedVersionKey) == true) return;

      final dio = Dio(BaseOptions(
        headers: const {'User-Agent': 'com.hamrospace.app'},
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        // treat non-200 as errors
        validateStatus: (s) => s != null && s >= 200 && s < 300,
      ));

      for (var z = 0; z <= maxZoom; z++) {
        final range = _tileRangeForBounds(nepalBounds, z);
        for (var x = range.minX; x <= range.maxX; x++) {
          for (var y = range.minY; y <= range.maxY; y++) {
            final url = _tileUrlFor(z, x, y);
            try {
              final cached = await instance.getTile(url);
              if (cached != null && !cached.metadata.isStale) continue;
              final res = await dio.get<List<int>>(url,
                  options: Options(responseType: ResponseType.bytes));
              final data = res.data;
              if (data == null || data.isEmpty) continue;
              final bytes = Uint8List.fromList(data);
              final headers = <String, String>{};
              res.headers.forEach((name, values) {
                if (values.isNotEmpty) headers[name] = values.join(',');
              });
              final meta = CachedMapTileMetadata.fromHttpHeaders(
                headers,
                warnOnFallbackUsage: Uri.parse(url),
                fallbackFreshnessAge: const Duration(days: 30),
              );
              await instance.putTile(url: url, metadata: meta, bytes: bytes);
            } catch (_) {
              // Best-effort: skip failed tile and continue.
            }
            await Future<void>.delayed(const Duration(milliseconds: 120));
          }
        }
      }

      await prefs.setBool(_seedVersionKey, true);
    } catch (_) {
      // Best-effort; will retry next launch.
    } finally {
      _seeding = false;
    }
  }

  static String _tileUrlFor(int z, int x, int y) {
    final dark = AppConfig.mapStyle == 'dark';
    if (AppConfig.mapApiKey.isEmpty) {
      return 'https://tile.openstreetmap.org/$z/$x/$y.png';
    }
    final style = dark ? 'dark_all' : 'voyager';
    // Preseed standard-resolution tiles (no @2x) to save space.
    return 'https://basemaps.cartocdn.com/rastertiles/$style/$z/$x/$y.png?key=${AppConfig.mapApiKey}';
  }

  static _TileRange _tileRangeForBounds(LatLngBounds bounds, int z) {
    final nw = _tileCoord(bounds.north, bounds.west, z);
    final se = _tileCoord(bounds.south, bounds.east, z);
    return _TileRange(
      minX: math.min(nw.x, se.x),
      maxX: math.max(nw.x, se.x),
      minY: math.min(nw.y, se.y),
      maxY: math.max(nw.y, se.y),
    );
  }

  static _TileXY _tileCoord(double lat, double lon, int z) {
    final n = math.pow(2, z).toDouble();
    final x = ((lon + 180.0) / 360.0 * n).floor().clamp(0, n.toInt() - 1);
    final latRad = lat * math.pi / 180.0;
    final y = ((1.0 - math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi) / 2.0 * n)
        .floor()
        .clamp(0, n.toInt() - 1);
    return _TileXY(x: x, y: y);
  }
}

class _TileRange {
  const _TileRange({required this.minX, required this.maxX, required this.minY, required this.maxY});
  final int minX;
  final int maxX;
  final int minY;
  final int maxY;
}

class _TileXY {
  const _TileXY({required this.x, required this.y});
  final int x;
  final int y;
}
