import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a location pin in Google Maps.
Uri googleMapsLocationUri(double latitude, double longitude) {
  return Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': '$latitude,$longitude',
  });
}

/// Opens a text address or place query in Google Maps.
Uri googleMapsQueryUri(String query) {
  return Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': query,
  });
}

/// Android `geo:` intent that opens the native maps app at a pin directly.
Uri googleMapsGeoUri(double latitude, double longitude) {
  return Uri.parse('geo:$latitude,$longitude?q=$latitude,$longitude');
}

/// iOS Google Maps app scheme for a location pin.
Uri googleMapsIosLocationUri(double latitude, double longitude) {
  return Uri.parse('comgooglemaps://?q=$latitude,$longitude');
}

/// Google Maps directions page. Works in a browser and opens the Maps app when
/// it is installed.
Uri googleMapsDirectionsUri(double latitude, double longitude) {
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '$latitude,$longitude',
    'travelmode': 'driving',
  });
}

/// Android intent that starts turn-by-turn navigation immediately.
Uri googleMapsNavigationUri(double latitude, double longitude) {
  return Uri.parse('google.navigation:q=$latitude,$longitude&mode=d');
}

/// iOS Google Maps app scheme for driving directions.
Uri googleMapsIosDirectionsUri(double latitude, double longitude) {
  return Uri.parse(
    'comgooglemaps://?daddr=$latitude,$longitude&directionsmode=driving',
  );
}

/// Opens Google Maps directions, preferring the native app and falling back to
/// the Google Maps website. Returns `false` when nothing could handle it.
Future<bool> launchGoogleMapsDirections(
    double latitude, double longitude) async {
  if (!kIsWeb) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      if (await _tryLaunch(googleMapsNavigationUri(latitude, longitude))) {
        return true;
      }
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      if (await _tryLaunch(googleMapsIosDirectionsUri(latitude, longitude))) {
        return true;
      }
    }
  }

  // Fallback: open the location directly in Google Maps (reliable across platforms/browsers).
  final openedDirections = await _tryLaunch(googleMapsDirectionsUri(latitude, longitude));
  if (openedDirections) return true;
  return launchGoogleMapsLocation(latitude, longitude);
}

/// Opens the location pin directly in Google Maps.
Future<bool> launchGoogleMapsLocation(double latitude, double longitude) async {
  if (!kIsWeb) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      if (await _tryLaunch(googleMapsGeoUri(latitude, longitude))) {
        return true;
      }
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      if (await _tryLaunch(googleMapsIosLocationUri(latitude, longitude))) {
        return true;
      }
    }
  }
  return _tryLaunch(googleMapsLocationUri(latitude, longitude));
}

/// Opens a place or address query directly in Google Maps.
Future<bool> launchGoogleMapsQuery(String query) async {
  return _tryLaunch(googleMapsQueryUri(query));
}

Future<bool> _tryLaunch(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
