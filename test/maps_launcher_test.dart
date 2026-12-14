import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/utils/maps_launcher.dart';

void main() {
  test('Google Maps directions URL points at the listing coordinates', () {
    final uri = googleMapsDirectionsUri(27.7172, 85.3240);

    expect(uri.scheme, 'https');
    expect(uri.host, 'www.google.com');
    expect(uri.path, '/maps/dir/');
    expect(uri.queryParameters['destination'], '27.7172,85.324');
    expect(uri.queryParameters['travelmode'], 'driving');
  });

  test('Android navigation intent starts turn-by-turn navigation', () {
    final uri = googleMapsNavigationUri(27.7172, 85.3240);

    expect(uri.scheme, 'google.navigation');
    expect(uri.toString(), 'google.navigation:q=27.7172,85.324&mode=d');
  });

  test('iOS scheme asks Google Maps for driving directions', () {
    final uri = googleMapsIosDirectionsUri(27.7172, 85.3240);

    expect(uri.scheme, 'comgooglemaps');
    expect(uri.queryParameters['daddr'], '27.7172,85.324');
    expect(uri.queryParameters['directionsmode'], 'driving');
  });

  test('Google Maps location URLs point at the listing coordinates', () {
    final webUri = googleMapsLocationUri(27.7172, 85.3240);
    expect(webUri.scheme, 'https');
    expect(webUri.host, 'www.google.com');
    expect(webUri.path, '/maps/search/');
    expect(webUri.queryParameters['query'], '27.7172,85.324');

    final geoUri = googleMapsGeoUri(27.7172, 85.3240);
    expect(geoUri.scheme, 'geo');
    expect(geoUri.toString(), 'geo:27.7172,85.324?q=27.7172,85.324');

    final queryUri = googleMapsQueryUri('Traffic Chowk, Biratnagar');
    expect(queryUri.queryParameters['query'], 'Traffic Chowk, Biratnagar');
  });
}
