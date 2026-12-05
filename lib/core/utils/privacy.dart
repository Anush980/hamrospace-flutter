import 'package:latlong2/latlong.dart';

/// Guests see only the area, never the exact spot, until a booking is accepted.
///
/// NOTE: this is a client-side courtesy. The API still returns the exact address and coordinates,
/// so for real protection the backend should withhold them until a booking is confirmed.

/// "Lal Darbar Marg, Kamalpokhari, Narayan Chour" -> "Kamalpokhari, Narayan Chour".
/// Addresses with one or two parts (already just an area) are returned as they are.
String publicArea(String address) {
  final parts = address.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  if (parts.length > 2) return parts.skip(1).join(', ');
  return address.trim();
}

int _hash(String s) {
  var h = 0;
  for (final c in s.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return h;
}

/// Radius of the circle drawn instead of a pin. Always larger than the max offset below.
const double approxRadiusMeters = 600;

/// A stable, listing-specific offset (150 to 400 m) so a listing always appears in the same
/// approximate place on the map, but never on its real entrance.
LatLng fuzzPoint(String id, double latitude, double longitude) {
  final h = _hash(id);
  final bearing = (h % 360).toDouble();
  final meters = 150 + (h ~/ 360) % 250;
  return const Distance().offset(LatLng(latitude, longitude), meters.toDouble(), bearing);
}
