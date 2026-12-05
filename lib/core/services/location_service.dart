import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);
  final double latitude;
  final double longitude;

  /// Kathmandu, used when no location is available.
  static const kathmandu = GeoPoint(27.7172, 85.3240);
}

/// One-shot device location (no continuous tracking).
/// Order: current fix, then last known position, then a friendly failure.
class LocationService {
  const LocationService();

  Future<Result<GeoPoint>> currentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return await _lastKnownOr(const Failure(
          type: FailureType.forbidden,
          message: 'Location is turned off. Turn on GPS and try again.',
        ));
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return await _lastKnownOr(const Failure(
          type: FailureType.forbidden,
          message: 'Location permission was denied.',
        ));
      }
      if (permission == LocationPermission.deniedForever) {
        return const Err(Failure(
          type: FailureType.forbidden,
          message: 'Location permission is blocked. Enable it in the app settings.',
        ));
      }

      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 12),
          ),
        );
        return Success(GeoPoint(pos.latitude, pos.longitude));
      } on TimeoutException {
        return await _lastKnownOr(const Failure(
          type: FailureType.timeout,
          message: 'Could not get your location. Try again outdoors.',
        ));
      }
    } catch (e) {
      return Err(Failure(type: FailureType.unknown, message: 'Could not get your location.'));
    }
  }

  Future<Result<GeoPoint>> _lastKnownOr(Failure failure) async {
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return Success(GeoPoint(last.latitude, last.longitude));
    } catch (_) {}
    return Err(failure);
  }
}
