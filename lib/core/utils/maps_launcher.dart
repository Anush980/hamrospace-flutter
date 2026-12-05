import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Google Maps directions page. Works in a browser and opens the Maps app when
/// it is installed.
Uri googleMapsDirectionsUri(double latitude, double longitude) {
  return Uri.parse(
    'https://www.google.com/maps/dir/?api=1'
    '&destination=$latitude,$longitude'
    '&travelmode=driving',
  );
}

/// Android intent that starts turn-by-turn navigation immediately.
Uri googleMapsNavigationUri(double latitude, double longitude) {
  return Uri.parse('google.navigation:q=$latitude,$longitude');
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

  return _tryLaunch(googleMapsDirectionsUri(latitude, longitude));
}

Future<bool> _tryLaunch(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
