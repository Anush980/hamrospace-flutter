import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/amenity/presentation/providers/amenity_providers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_metadata_providers.dart';
import 'package:hamrospace/features/search/presentation/providers/search_providers.dart';
import 'package:hamrospace/features/search/presentation/screens/search_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DeniedLocationService extends LocationService {
  const _DeniedLocationService();

  @override
  Future<Result<GeoPoint>> currentLocation() async => const Err(
        Failure(
          type: FailureType.forbidden,
          message: 'Location permission was denied',
        ),
      );
}

Future<ProviderContainer> _pumpSearch(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      locationServiceProvider.overrideWithValue(const _DeniedLocationService()),
      listingTypesProvider.overrideWith((ref) async => const [
            ListingTypeInfo(id: 't-house', code: 'HOUSE', name: 'House'),
            ListingTypeInfo(id: 't-room', code: 'ROOM', name: 'Room'),
          ]),
      amenitiesProvider.overrideWith((ref) async => const <Amenity>[]),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const SearchScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // Let the auth bootstrap's splash-delay timer finish before the test ends.
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('sort row shows best match and price only', (tester) async {
    final container = await _pumpSearch(tester);

    expect(find.text('Best match'), findsOneWidget);
    expect(find.text('Price'), findsOneWidget);
    expect(find.text('Nearest'), findsNothing);
    expect(container.read(searchSortProvider), SearchSort.bestMatch);
    expect(tester.takeException(), isNull);
  });

  testWidgets('price button starts low to high then toggles direction',
      (tester) async {
    final container = await _pumpSearch(tester);

    await tester.tap(find.byKey(const Key('sort-price')));
    await tester.pumpAndSettle();
    expect(container.read(searchSortProvider), SearchSort.priceLowToHigh);

    await tester.tap(find.byKey(const Key('sort-price')));
    await tester.pumpAndSettle();
    expect(container.read(searchSortProvider), SearchSort.priceHighToLow);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filters no longer contain the sort controls', (tester) async {
    await _pumpSearch(tester);

    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();

    expect(find.text('Sort by'), findsNothing);
    expect(find.text('Price range'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
