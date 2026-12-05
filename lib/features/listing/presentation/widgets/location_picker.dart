import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/animated_pin.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_map.dart';
import 'package:latlong2/latlong.dart';

/// Uber-style picker: the pin stays at the centre, the user moves the map under it.
/// The coordinates are only reported to the parent once the user has moved the map
/// or used GPS, so a default location is never saved by accident.
class LocationPicker extends ConsumerStatefulWidget {
  const LocationPicker({super.key, required this.onChanged, this.initial, this.onAddress});

  final LatLng? initial;
  final void Function(double latitude, double longitude) onChanged;

  /// Called with a reverse-geocoded address when the user taps "Fill address".
  final void Function(String address)? onAddress;

  @override
  ConsumerState<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends ConsumerState<LocationPicker> {
  final _controller = MapController();
  late LatLng _center =
      widget.initial ?? LatLng(GeoPoint.kathmandu.latitude, GeoPoint.kathmandu.longitude);
  bool _moving = false;
  Timer? _settle;
  bool _locating = false;
  bool _geocoding = false;
  LatLng? _me;

  @override
  void dispose() {
    _settle?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _locate() async {
    setState(() => _locating = true);
    final result = await ref.read(locationServiceProvider).currentLocation();
    if (!mounted) return;
    setState(() => _locating = false);
    result.fold((f) => _snack(f.displayMessage), (pt) {
      final me = LatLng(pt.latitude, pt.longitude);
      setState(() {
        _me = me;
        _center = me;
      });
      _controller.move(me, 17);
      widget.onChanged(me.latitude, me.longitude);
    });
  }

  Future<void> _fillAddress() async {
    setState(() => _geocoding = true);
    final address = await ref.read(reverseGeocoderProvider).addressFor(_center.latitude, _center.longitude);
    if (!mounted) return;
    setState(() => _geocoding = false);
    if (address == null) {
      _snack('Could not find an address for this spot. Type it in.');
    } else {
      widget.onAddress?.call(address);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        height: 320,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned.fill(
            child: AppMap(
              center: _center,
              zoom: 16,
              controller: _controller,
              markers: [if (_me != null) myLocationMarker(_me!)],
              onPositionChanged: (camera, hasGesture) {
                _center = camera.center;
                if (hasGesture && !_moving) setState(() => _moving = true);
                _settle?.cancel();
                _settle = Timer(const Duration(milliseconds: 350), () {
                  if (mounted && _moving) setState(() => _moving = false);
                });
                if (hasGesture) widget.onChanged(camera.center.latitude, camera.center.longitude);
              },
            ),
          ),
          // Fixed centre pin: lifts while dragging, drops with a bounce.
          Center(child: IgnorePointer(child: AnimatedCenterPin(lifted: _moving))),
          Positioned(right: 10, bottom: 28, child: MapControls(controller: _controller)),
        ]),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: AppButton(
            label: 'Use my location',
            icon: Icons.my_location_rounded,
            variant: AppButtonVariant.secondary,
            loading: _locating,
            onPressed: _locate,
          ),
        ),
        if (widget.onAddress != null) ...[
          const SizedBox(width: 10),
          Expanded(
            child: AppButton(
              label: 'Fill address',
              icon: Icons.place_outlined,
              variant: AppButtonVariant.secondary,
              loading: _geocoding,
              onPressed: _fillAddress,
            ),
          ),
        ],
      ]),
      const SizedBox(height: 8),
      Text('Move the map so the pin sits on the entrance of your place.',
          style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
