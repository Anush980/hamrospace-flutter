import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/services/map_tile_cache_service.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/animated_pin.dart';
import 'package:latlong2/latlong.dart';

/// Map using CARTO "Voyager" (light) and "Dark Matter" (dark): OpenStreetMap data drawn in a
/// Google-Maps-like style. CARTO needs a free API key (MAP_API_KEY in env.json); without one
/// the map uses plain OSM tiles. Attribution is required. Google's own tiles cannot be used
/// without a key and their terms forbid it.
class AppMap extends StatelessWidget {
  const AppMap({
    super.key,
    required this.center,
    this.zoom = 15,
    this.minZoom = 5,
    this.maxZoom = 19,
    this.controller,
    this.markers = const [],
    this.interactive = true,
    this.onTap,
    this.onPositionChanged,
    this.layersBelow = const [],
    this.children = const [],
    this.onMapReady,
  });

  final LatLng center;
  final double zoom;
  final double minZoom;
  final double maxZoom;
  final MapController? controller;
  final List<Marker> markers;
  final bool interactive;
  final void Function(LatLng point)? onTap;
  final void Function(MapCamera camera, bool hasGesture)? onPositionChanged;

  /// Extra layers (e.g. a radius circle) drawn under the markers.
  final List<Widget> layersBelow;
  final List<Widget> children;
  final VoidCallback? onMapReady;

  static const _osm = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static String _tileUrl(bool dark) {
    // No key: plain OSM instead of CARTO's "API KEY REQUIRED" watermarked tiles.
    if (AppConfig.mapApiKey.isEmpty) return _osm;
    final style = dark ? 'dark_all' : 'voyager';
    // {r} becomes @2x on high-density phones: sharp text and roads instead of blurry tiles.
    return 'https://basemaps.cartocdn.com/rastertiles/$style/{z}/{x}/{y}{r}.png?key=${AppConfig.mapApiKey}';
  }

  @override
  Widget build(BuildContext context) {
    final themeDark = Theme.of(context).brightness == Brightness.dark;
    final dark = AppConfig.mapStyle == 'dark' ||
        (AppConfig.mapStyle != 'light' && themeDark);
    final hasKey = AppConfig.mapApiKey.isNotEmpty;
    final p = context.palette;
    final attribution = hasKey
        ? '\u00a9 OpenStreetMap contributors \u00a9 CARTO'
        : '\u00a9 OpenStreetMap contributors';

    TileLayer baseLayer({required int maxNativeZoom, int minNativeZoom = 0, double? minZoom, double? maxZoom}) =>
        TileLayer(
          urlTemplate: _tileUrl(dark),
          fallbackUrl: _osm,
          tileProvider: NetworkTileProvider(cachingProvider: MapTileCacheService.instance),
          retinaMode: hasKey && RetinaMode.isHighDensity(context),
          userAgentPackageName: 'com.hamrospace.app',
          minNativeZoom: minNativeZoom,
          maxNativeZoom: maxNativeZoom,
          minZoom: minZoom ?? this.minZoom,
          maxZoom: maxZoom ?? this.maxZoom,
          keepBuffer: 8,
          panBuffer: 1,
        );

    return Stack(
      fit: StackFit.expand,
      children: [
        FlutterMap(
          mapController: controller,
          options: MapOptions(
            initialCenter: center,
            initialZoom: zoom,
            minZoom: minZoom,
            maxZoom: maxZoom,
            backgroundColor: p.mapBg,
            cameraConstraint: CameraConstraint.containCenter(bounds: MapTileCacheService.nepalBounds),
            onMapReady: () {
              // Warm Nepal overview tiles once in background (cached on disk).
              // ignore: discarded_futures
              MapTileCacheService.preseedNepal(maxZoom: 12);
              onMapReady?.call();
            },
            onTap: onTap == null ? null : (_, point) => onTap!(point),
            onPositionChanged: onPositionChanged == null
                ? null
                : (camera, hasGesture) => onPositionChanged!(camera, hasGesture),
            interactionOptions: InteractionOptions(
              flags: interactive
                  ? InteractiveFlag.all & ~InteractiveFlag.rotate
                  : InteractiveFlag.none,
            ),
          ),
          children: [
            // Low-zoom base (z0-z12): cached/preseeded for Nepal. When zoomed
            // beyond z12 before detail tiles load, this upscales (slightly
            // blurry) instead of showing blank/background.
            baseLayer(maxNativeZoom: 12),
            // Sharp detail overlay (z13+): loads on demand and is cached.
            baseLayer(minNativeZoom: 13, minZoom: 13.0, maxNativeZoom: hasKey ? 20 : 19),
            ...layersBelow,
            if (markers.isNotEmpty) MarkerLayer(markers: markers),
            ...children,
          ],
        ),
        // Plain, compact attribution text. flutter_map's built-in attribution
        // box overflows inside small previews and looks like a stray button.
        Align(
          alignment: Alignment.bottomRight,
          child: IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.only(right: 6, bottom: 4),
              child: Text(
                attribution,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9,
                  height: 1.2,
                  color: p.body.withValues(alpha: 0.72),
                  shadows: [
                    Shadow(color: p.surface, blurRadius: 2),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Slim pin whose tip sits exactly on [point].
Marker pinMarker(LatLng point, Color color) => Marker(
      point: point,
      width: 30,
      height: 46,
      alignment: Alignment.topCenter,
      child: PinGlyph(color: color, height: 46),
    );

/// Blue "you are here" dot.
Marker myLocationMarker(LatLng point) => Marker(
      point: point,
      width: 22,
      height: 22,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF4285F4),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6)],
        ),
      ),
    );

/// Round floating buttons (zoom in / out / my location), like Google Maps.
class MapControls extends StatelessWidget {
  const MapControls({super.key, required this.controller, this.onLocate});
  final MapController controller;
  final VoidCallback? onLocate;

  void _zoom(double delta) {
    final cam = controller.camera;
    controller.move(cam.center, (cam.zoom + delta).clamp(3, 19).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget btn(IconData icon, String tip, VoidCallback? onTap) => Material(
          color: p.surface,
          elevation: 3,
          shadowColor: Colors.black45,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: tip,
            icon: Icon(icon, color: p.ink),
            onPressed: onTap,
          ),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      btn(Icons.add_rounded, 'Zoom in', () => _zoom(1)),
      const SizedBox(height: 8),
      btn(Icons.remove_rounded, 'Zoom out', () => _zoom(-1)),
      if (onLocate != null) ...[
        const SizedBox(height: 8),
        btn(Icons.my_location_rounded, 'My location', onLocate),
      ],
    ]);
  }
}
