import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/amenity/presentation/providers/amenity_providers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_metadata_providers.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/presentation/screens/add_listing_screen.dart';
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

ListingTypeInfo _type(String id, String code, String name,
        {List<ListingPurpose> purposes = const [ListingPurpose.forRent],
        List<BookingMode> bookingModes = BookingMode.values}) =>
    ListingTypeInfo(
      id: id,
      code: code,
      name: name,
      allowedPurposes: purposes,
      allowedBookingModes: bookingModes,
    );

ListingDetail _listing({
  required String typeId,
  PropertyType propertyType = PropertyType.house,
  String title = 'A place in Kathmandu',
  String description = 'A bright and comfortable place.',
  ListingPurpose purpose = ListingPurpose.forRent,
}) =>
    ListingDetail(
      id: 'listing-1',
      title: title,
      description: description,
      rent: 20000,
      address: 'Kamalpokhari, Kathmandu',
      latitude: 27.7172,
      longitude: 85.3240,
      status: ListingStatus.active,
      pricingType: PricingType.perMonth,
      propertyType: propertyType,
      roomType: RoomType.entirePlace,
      purpose: purpose,
      listingType: _type(typeId, 'HOUSE', 'House'),
    );

List<Override> _baseOverrides() {
  return [
    locationServiceProvider.overrideWithValue(const _DeniedLocationService()),
  ];
}

Future<void> _pump(
  WidgetTester tester, {
  ListingDetail? initial,
  List<ListingTypeInfo>? types,
  List<Amenity>? amenities,
  ListingFormConfig? formConfig,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final overrides = <Override>[
    ..._baseOverrides(),
    currentUserKeyProvider.overrideWithValue('test@example.com'),
    sharedPreferencesProvider.overrideWithValue(prefs),
  ];
  if (types != null) {
    overrides.add(listingTypesProvider.overrideWith((ref) async => types));
  }
  if (amenities != null) {
    overrides.add(amenitiesProvider.overrideWith((ref) async => amenities));
  }
  if (formConfig != null) {
    overrides.add(listingFormConfigProvider.overrideWith(
      (ref, id) async => formConfig,
    ));
  }

  final container = ProviderContainer(overrides: overrides);
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: AddListingScreen(initial: initial),
      ),
    ),
  );
  // Avoid pumpAndSettle hanging on framework animations in this environment.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('Room shows only private/shared, House shows all three, '
      'Land skips the guest-access step', (tester) async {
    final room = _type('room-id', 'ROOM', 'Room');
    final house = _type('house-id', 'HOUSE', 'House');
    final land = _type('land-id', 'LAND', 'Land',
        purposes: const [ListingPurpose.forSale]);
    final config = ListingFormConfig(
      listingType: room,
      specifications: const [
        FormSpecification(
          id: 'rt',
          code: 'room_type',
          name: 'Room type',
          inputType: SpecInputType.select,
          options: ['ENTIRE_PLACE', 'PRIVATE_ROOM', 'SHARED_ROOM'],
          required: true,
          displayOrder: 1,
        ),
      ],
      amenities: const [],
    );
    await _pump(tester, types: [room, house, land], formConfig: config);

    // Select the Room type and continue to the guest-access question.
    await tester.tap(find.byKey(const Key('wizard-type-ROOM')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('wizard-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('wizard-room-option-privateRoom')), findsOneWidget);
    expect(find.byKey(const Key('wizard-room-option-sharedRoom')), findsOneWidget);
    expect(find.byKey(const Key('wizard-room-option-entirePlace')), findsNothing);

    // Back preserves the wizard state and returns to the type question.
    await tester.tap(find.byKey(const Key('wizard-back')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(const Key('wizard-type-HOUSE')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('wizard-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('wizard-room-option-entirePlace')), findsOneWidget);
    expect(find.byKey(const Key('wizard-room-option-privateRoom')), findsOneWidget);
    expect(find.byKey(const Key('wizard-room-option-sharedRoom')), findsOneWidget);
  });

  testWidgets('Land skips the guest-access step', (tester) async {
    final land = _type('land-id', 'LAND', 'Land',
        purposes: const [ListingPurpose.forSale]);
    final landConfig = ListingFormConfig(
      listingType: land,
      specifications: const [
        FormSpecification(
          id: 'la',
          code: 'land_area',
          name: 'Land area',
          inputType: SpecInputType.number,
          required: true,
          displayOrder: 1,
        ),
        FormSpecification(
          id: 'lu',
          code: 'land_unit',
          name: 'Land unit',
          inputType: SpecInputType.select,
          options: ['Aana', 'Sq. Ft.'],
          required: true,
          displayOrder: 2,
        ),
      ],
      amenities: const [],
    );
    await _pump(tester, types: [land], formConfig: landConfig);

    final landTile = find.byKey(const Key('wizard-type-LAND'));
    await tester.scrollUntilVisible(landTile, 200, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(landTile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(const Key('wizard-steps-without-guest-access')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('wizard-room-option-entirePlace')), findsNothing);
  });

  testWidgets('Land basics has no bedrooms or guests fields', (tester) async {
    final type = _type('land-id', 'LAND', 'Land',
        purposes: const [ListingPurpose.forSale]);
    final landConfig = ListingFormConfig(
      listingType: type,
      specifications: const [
        FormSpecification(
          id: 'la',
          code: 'land_area',
          name: 'Land area',
          inputType: SpecInputType.number,
          required: true,
          displayOrder: 1,
        ),
        FormSpecification(
          id: 'lu',
          code: 'land_unit',
          name: 'Land unit',
          inputType: SpecInputType.select,
          options: ['Aana', 'Sq. Ft.'],
          required: true,
          displayOrder: 2,
        ),
      ],
      amenities: const [],
    );
    await _pump(
      tester,
      initial: _listing(
        typeId: type.id,
        propertyType: PropertyType.land,
        purpose: ListingPurpose.forSale,
      ),
      types: [type],
      formConfig: landConfig,
    );

    expect(find.text('Review and save'), findsOneWidget);
    await tester.tap(find.byKey(const Key('wizard-edit-details')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tell us about the land'), findsOneWidget);
    expect(find.byKey(const Key('wizard-bedrooms-stepper')), findsNothing);
    expect(find.byKey(const Key('wizard-guests-stepper')), findsNothing);
    expect(find.byKey(const Key('wizard-beds-stepper')), findsNothing);
    expect(find.byKey(const Key('wizard-bathrooms-stepper')), findsNothing);
    expect(find.text('Bedrooms'), findsNothing);
    expect(find.text('Guests'), findsNothing);
    expect(find.textContaining('hidden for land'), findsNothing);
  });

  testWidgets('amenity and booking-mode lists show only allowed options',
      (tester) async {
    const typeId = 'house-id';
    final type = _type(typeId, 'HOUSE', 'House',
        bookingModes: const [BookingMode.direct, BookingMode.request]);
    final config = ListingFormConfig(
      listingType: type,
      specifications: const [
        FormSpecification(
          id: 's1',
          code: 'bedrooms',
          name: 'Bedrooms',
          inputType: SpecInputType.number,
        ),
      ],
      amenities: const ['a1', 'a3'],
    );
    await _pump(
      tester,
      initial: _listing(typeId: typeId),
      types: [type],
      amenities: const [
        Amenity(id: 'a1', name: 'WiFi', featured: true),
        Amenity(id: 'a2', name: 'Parking', featured: true),
        Amenity(id: 'a3', name: 'Water 24/7'),
      ],
      formConfig: config,
    );

    final editPrice = find.byKey(const Key('wizard-edit-price'));
    await tester.scrollUntilVisible(editPrice, 120, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(editPrice);
    await tester.pump();
    await tester.tap(editPrice, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Price and terms'), findsOneWidget);
    expect(find.byKey(const Key('wizard-booking-mode-direct')), findsOneWidget);
    expect(find.byKey(const Key('wizard-booking-mode-request')), findsOneWidget);
    expect(find.byKey(const Key('wizard-booking-mode-inquiry')), findsNothing);

    // Return to review, then open the amenities question.
    await tester.tap(find.byKey(const Key('wizard-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final editAmenities = find.byKey(const Key('wizard-edit-amenities'));
    await tester.scrollUntilVisible(editAmenities, 120, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(editAmenities);
    await tester.pump();
    await tester.tap(editAmenities, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('wizard-amenity-a1')), findsOneWidget);
    expect(find.byKey(const Key('wizard-amenity-a3')), findsOneWidget);
    expect(find.byKey(const Key('wizard-amenity-a2')), findsNothing);
  });

  testWidgets('Continue is disabled until required fields are valid',
      (tester) async {
    const typeId = 'house-id';
    await _pump(
      tester,
      initial: _listing(typeId: typeId),
      types: [_type(typeId, 'HOUSE', 'House')],
    );

    await tester.tap(find.byKey(const Key('wizard-edit-title')));
    await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byKey(const Key('wizard-title-field')), '');
    await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
    AppButton disabled = tester.widget<AppButton>(
      find.byKey(const Key('wizard-continue')),
    );
    expect(disabled.onPressed, isNull);

    await tester.enterText(
        find.byKey(const Key('wizard-title-field')), 'My lovely flat');
    await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
    AppButton enabled = tester.widget<AppButton>(
      find.byKey(const Key('wizard-continue')),
    );
    expect(enabled.onPressed, isNotNull);

    // Navigation is gated on the description too.
    await tester.enterText(find.byKey(const Key('wizard-description-field')), '');
    await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
    disabled = tester.widget<AppButton>(find.byKey(const Key('wizard-continue')));
    expect(disabled.onPressed, isNull);
  });

  testWidgets('Config-driven room basics renders only configured specs', (tester) async {
    final type = _type('room-id', 'ROOM', 'Room');
    final config = ListingFormConfig(
      listingType: type,
      specifications: const [
        FormSpecification(
          id: 's1',
          code: 'max_guests',
          name: 'Max guests',
          inputType: SpecInputType.number,
          required: true,
          displayOrder: 1,
        ),
        FormSpecification(
          id: 's2',
          code: 'bathrooms',
          name: 'Bathrooms',
          inputType: SpecInputType.number,
          required: true,
          displayOrder: 2,
        ),
      ],
      amenities: const [],
    );
    await _pump(
      tester,
      initial: _listing(
        typeId: type.id,
        propertyType: PropertyType.room,
        purpose: ListingPurpose.forRent,
      ),
      types: [type],
      formConfig: config,
    );

    await tester.tap(find.byKey(const Key('wizard-edit-details')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('wizard-guests-stepper')), findsOneWidget);
    expect(find.byKey(const Key('wizard-bathrooms-stepper')), findsOneWidget);
    expect(find.byKey(const Key('wizard-bedrooms-stepper')), findsNothing);
    expect(find.byKey(const Key('wizard-beds-stepper')), findsNothing);
  });

  testWidgets('Empty listing types shows an empty state with retry', (tester) async {
    await _pump(tester, types: const [], formConfig: null);
    expect(find.text('No listing types yet'), findsOneWidget);
    expect(find.byKey(const Key('wizard-types-retry')), findsOneWidget);
  });

  testWidgets('Long choice lists use dropdowns, short lists use chips, and required fields show errors', (tester) async {
    final type = _type('house-id', 'HOUSE', 'House');
    final config = ListingFormConfig(
      listingType: type,
      specifications: const [
        FormSpecification(
          id: 's-facing', code: 'facing', name: 'Facing', inputType: SpecInputType.select,
          options: ['EAST', 'WEST', 'NORTH', 'SOUTH'], required: true, displayOrder: 1,
        ),
        FormSpecification(
          id: 's-cond', code: 'condition', name: 'Condition', inputType: SpecInputType.select,
          options: ['NEW', 'OLD'], required: true, displayOrder: 2,
        ),
        FormSpecification(
          id: 's-floors', code: 'floors', name: 'Floors', inputType: SpecInputType.number,
          required: true, displayOrder: 3,
        ),
      ],
      amenities: const [],
    );
    await _pump(
      tester,
      initial: _listing(typeId: type.id),
      types: [type],
      formConfig: config,
    );
    await tester.tap(find.byKey(const Key('wizard-edit-details')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('wizard-spec-facing')), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    expect(find.byKey(const Key('wizard-spec-condition')), findsOneWidget);
    expect(find.text('Condition *'), findsOneWidget);
    expect(find.text('Floors *'), findsOneWidget);
    expect(find.text('Floors is required.'), findsOneWidget);
  });

  testWidgets('Wizard renders on a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final type = _type('house-id', 'HOUSE', 'House');
    await _pump(
      tester,
      types: [type],
      formConfig: ListingFormConfig(listingType: type, specifications: const [], amenities: const []),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('wizard-type-HOUSE')), findsOneWidget);
  });
}
