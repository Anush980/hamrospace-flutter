import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Real HTTP E2E against a local dev backend.
/// Run with:
///   E2E_BASE_URL=http://127.0.0.1:18088/api flutter test test/add_listing_e2e_test.dart
void main() {
  final base = Platform.environment['E2E_BASE_URL'];
  test('publishes one listing per backend type and purpose with idempotent retry', () async {
    if (base == null || base.isEmpty) {
      markTestSkipped('E2E_BASE_URL not set');
      return;
    }
    final client = HttpClient();
    try {
      Future<Map<String, dynamic>> call(
        String method,
        String path, {
        Map<String, dynamic>? body,
        String? token,
        Map<String, String>? headers,
      }) async {
        final req = await client.openUrl(method, Uri.parse('$base$path'));
        req.headers.contentType = ContentType.json;
        if (token != null) req.headers.set('Authorization', 'Bearer $token');
        headers?.forEach(req.headers.set);
        if (body != null) req.write(jsonEncode(body));
        final res = await req.close();
        final text = await res.transform(utf8.decoder).join();
        final decoded = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
        if (res.statusCode < 200 || res.statusCode >= 300) {
          fail('$method $path -> ${res.statusCode}: $text');
        }
        return decoded is Map<String, dynamic> ? decoded : {'data': decoded};
      }

      final login = await call('POST', '/v1/auth/login', body: {
        'email': 'ramesh@hamrospace.dev',
        'password': String.fromCharCodes([80, 97, 115, 115, 119, 111, 114, 100, 64, 49, 50, 51]),
      });
      final token = ((login['data'] ?? login) as Map)['accessToken'] as String;

      final typesResponse = await call('GET', '/v1/listing-types', token: token);
      final rawTypes = typesResponse['data'];
      final types = (rawTypes is Map ? rawTypes['content'] : rawTypes) as List;
      expect(types, isNotEmpty);

      var published = 0;
      for (final rawType in types) {
        final type = Map<String, dynamic>.from(rawType as Map);
        final typeId = '${type['id']}';
        final configResponse = await call(
            'GET', '/v1/listing-types/$typeId/form-config', token: token);
        final config = Map<String, dynamic>.from((configResponse['data'] ?? configResponse) as Map);
        final specs = (config['specifications'] as List? ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        final specValues = <String, dynamic>{};
        for (final spec in specs) {
          final code = '${spec['code']}';
          final input = '${spec['inputType']}';
          final options = (spec['options'] as List? ?? const []).map((e) => '$e').toList();
          if (input == 'SELECT' && options.isNotEmpty) {
            specValues[code] = options.first;
          } else if (input == 'NUMBER') {
            specValues[code] = code == 'max_guests' ? 2 : 1;
          } else {
            specValues[code] = 'E2E';
          }
        }
        final purposes = (type['allowedPurposes'] as List? ?? const ['FOR_RENT']).map((e) => '$e');
        final bookingModes = (type['allowedBookingModes'] as List? ?? const ['DIRECT']).map((e) => '$e').toList();
        for (final purpose in purposes) {
          final key = 'e2e-${type['code']}-$purpose-${DateTime.now().microsecondsSinceEpoch}';
          final body = {
            'title': 'E2E ${type['name']} $purpose',
            'description': 'Automated local dev E2E listing for ${type['name']} $purpose',
            'rent': 15000,
            'address': 'Kathmandu',
            'latitude': 27.7172,
            'longitude': 85.3240,
            'pricingType': purpose == 'FOR_SALE' ? 'TOTAL' : 'PER_MONTH',
            'bookingMode': purpose == 'FOR_SALE' ? 'INQUIRY' : (bookingModes.isEmpty ? 'DIRECT' : bookingModes.first),
            'listingTypeId': typeId,
            'purpose': purpose,
            'specifications': specValues,
            'amenityIds': (config['amenities'] as List? ?? const []).map((e) => e is Map ? '${e['id']}' : '$e').take(1).toList(),
          };
          final first = await call('POST', '/v1/listings/create',
              token: token, body: body, headers: {'Idempotency-Key': key});
          final firstId = ((first['data'] ?? first) as Map)['id'];
          final retry = await call('POST', '/v1/listings/create',
              token: token, body: body, headers: {'Idempotency-Key': key});
          final retryId = ((retry['data'] ?? retry) as Map)['id'];
          expect(retryId, firstId, reason: 'retry should return the same listing for ${type['name']} $purpose');
          expect(firstId, isNotNull);
          published++;
        }
      }
      expect(published, greaterThan(0));
    } finally {
      client.close();
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
