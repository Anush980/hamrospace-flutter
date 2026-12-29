import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/services/reverse_geocoder.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/pin_map_picker.dart';

class _OfflineGeocoder extends ReverseGeocoder {
  @override
  Future<String?> addressFor(double latitude, double longitude) async => null;
}

class _DeniedLocationService extends LocationService {
  const _DeniedLocationService();

  @override
  Future<Result<GeoPoint>> currentLocation() async => const Err(
        Failure(type: FailureType.forbidden, message: 'Location denied'),
      );
}

Future<void> _pumpPicker(
  WidgetTester tester, {
  required void Function(double, double, String?) onConfirm,
  String? initialAddress,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reverseGeocoderProvider.overrideWithValue(_OfflineGeocoder()),
        locationServiceProvider.overrideWithValue(const _DeniedLocationService()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: PinMapPicker(
            autoLocate: false,
            requireAddress: true,
            initialAddress: initialAddress,
            onConfirm: onConfirm,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('manual address lets the listing location step continue when lookup fails',
      (tester) async {
    double? lat;
    double? lng;
    String? address;
    await _pumpPicker(
      tester,
      onConfirm: (a, b, c) {
        lat = a;
        lng = b;
        address = c;
      },
    );

    AppButton confirm = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Confirm Location'),
    );
    expect(confirm.onPressed, isNull,
        reason: 'Address is required before continuing');

    await tester.enterText(
      find.byKey(const Key('map-address-field')),
      'Baneshwor, Kathmandu',
    );
    await tester.pump();

    confirm = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Confirm Location'),
    );
    expect(confirm.onPressed, isNotNull);
    await tester.tap(find.widgetWithText(AppButton, 'Confirm Location'));
    await tester.pump();

    expect(lat, isNotNull);
    expect(lng, isNotNull);
    expect(address, 'Baneshwor, Kathmandu');
  });

  testWidgets('existing address is prefilled and can be confirmed offline',
      (tester) async {
    String? address;
    await _pumpPicker(
      tester,
      initialAddress: 'Kamalpokhari, Kathmandu',
      onConfirm: (_, __, c) => address = c,
    );

    expect(find.text('Kamalpokhari, Kathmandu'), findsOneWidget);
    final confirm = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Confirm Location'),
    );
    expect(confirm.onPressed, isNotNull);
    await tester.tap(find.widgetWithText(AppButton, 'Confirm Location'));
    await tester.pump();
    expect(address, 'Kamalpokhari, Kathmandu');
  });
}
