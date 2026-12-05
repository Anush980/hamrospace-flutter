import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/app_map.dart';
import 'package:latlong2/latlong.dart';

/// Full-screen map for one place: floating back button, zoom + locate buttons
/// and a bottom card with the place name and address.
class ListingMapScreen extends ConsumerStatefulWidget {
  const ListingMapScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.title,
    this.address,
  });

  final double latitude;
  final double longitude;
  final String title;
  final String? address;

  @override
  ConsumerState<ListingMapScreen> createState() => _ListingMapScreenState();
}

class _ListingMapScreenState extends ConsumerState<ListingMapScreen> {
  final _controller = MapController();
  LatLng? _me;

  LatLng get _place => LatLng(widget.latitude, widget.longitude);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    final result = await ref.read(locationServiceProvider).currentLocation();
    if (!mounted) return;
    result.fold(
      (f) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.displayMessage))),
      (pt) {
        final me = LatLng(pt.latitude, pt.longitude);
        setState(() => _me = me);
        _controller.move(me, 16);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(
          child: AppMap(
            center: _place,
            zoom: 16,
            controller: _controller,
            markers: [
              pinMarker(_place, p.primary),
              if (_me != null) myLocationMarker(_me!)
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Material(
              color: p.surface,
              elevation: 3,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Back',
                icon: Icon(Icons.arrow_back_rounded, color: p.ink),
                onPressed: () => context.pop(),
              ),
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 140,
          child: MapControls(controller: _controller, onLocate: _locate),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: const [
                BoxShadow(color: Color(0x33000000), blurRadius: 16)
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title,
                      style: t.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  if (widget.address != null) ...[
                    const SizedBox(height: 4),
                    Text(widget.address!,
                        style: t.bodyMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
