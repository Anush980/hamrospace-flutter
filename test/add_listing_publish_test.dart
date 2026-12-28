import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/features/amenity/presentation/providers/amenity_providers.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_metadata_providers.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/screens/add_listing_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DeniedLocationService extends LocationService {
  const _DeniedLocationService();
  @override
  Future<Result<GeoPoint>> currentLocation() async => const Err(
        Failure(type: FailureType.forbidden, message: 'Location denied'),
      );
}

class _FakeRepo extends MockListingRepository {
  int createCalls = 0;
  int updateCalls = 0;
  final List<ListingCreateParams> createParams = [];
  final List<String> updateIds = [];
  final List<String> uploadIds = [];
  final List<ListingSummary> myListingsItems = [];
  late Future<Result<ListingDetail>> Function(ListingCreateParams) onCreate;
  late Future<Result<ListingDetail>> Function(String, ListingUpdateParams) onUpdate;
  late Future<Result<List<ListingImage>>> Function(String, List<String>) onUpload;

  @override
  Future<Result<PageResult<ListingSummary>>> myListings(
          ListingFilter filter, PageRequest page) async =>
      Success(PageResult<ListingSummary>(
        items: myListingsItems,
        page: 0,
        size: 50,
        totalElements: myListingsItems.length,
        totalPages: 1,
        hasNext: false,
        hasPrevious: false,
      ));

  @override
  Future<Result<ListingDetail>> create(ListingCreateParams params) {
    createCalls++;
    createParams.add(params);
    return onCreate(params);
  }

  @override
  Future<Result<ListingDetail>> update(String id, ListingUpdateParams params) {
    updateCalls++;
    updateIds.add(id);
    return onUpdate(id, params);
  }

  @override
  Future<Result<List<ListingImage>>> uploadImages(
      String listingId, List<String> filePaths) {
    uploadIds.add(listingId);
    return onUpload(listingId, filePaths);
  }
}

ListingTypeInfo _type() => const ListingTypeInfo(
      id: 'house-id',
      code: 'HOUSE',
      name: 'House',
      allowedPurposes: [ListingPurpose.forRent],
      allowedBookingModes: [BookingMode.direct],
    );

ListingFormConfig _config() => ListingFormConfig(
      listingType: _type(),
      specifications: const [],
      amenities: const [],
    );

ListingDetail _detail(String id) => ListingDetail(
      id: id,
      title: 'Recovered draft',
      description: 'Description',
      rent: 15000,
      address: 'Kathmandu',
      latitude: 27.7,
      longitude: 85.3,
      status: ListingStatus.active,
      pricingType: PricingType.perMonth,
      propertyType: PropertyType.house,
      roomType: RoomType.entirePlace,
      purpose: ListingPurpose.forRent,
    );

ListingSummary _summary(String id, String key) => ListingSummary(
      id: id,
      title: 'Recovered draft',
      rent: 15000,
      pricingType: PricingType.perMonth,
      propertyType: PropertyType.house,
      roomType: RoomType.entirePlace,
      address: 'Kathmandu',
      purpose: ListingPurpose.forRent,
      idempotencyKey: key,
    );

Map<String, dynamic> _reviewDraft() => {
      'type': 'HOUSE',
      'listingTypeId': 'house-id',
      'purpose': 'forRent',
      'space': 'entirePlace',
      'lat': 27.7,
      'lng': 85.3,
      'address': 'Kathmandu',
      'area': 'Baneshwor',
      'title': 'Recovered draft',
      'titleEdited': true,
      'description': 'Description',
      'descriptionEdited': true,
      'rent': '15000',
      'pricing': 'perMonth',
      'bookingMode': 'direct',
      'isThirdParty': true,
      'contactName': 'Host',
      'contactPhone': '9800000000',
      'step': 7,
      'photos': ['/tmp/missing-photo.jpg'],
      'amenities': <String>[],
      'specValues': <String, dynamic>{},
      'specTexts': <String, dynamic>{},
      'rules': <String>[],
      'customRules': <String>[],
    };

Future<_FakeRepo> _pump(WidgetTester tester, _FakeRepo repo) async {
  SharedPreferences.setMockInitialValues({
    'add_listing_draft_v3_host@example.com': jsonEncode(_reviewDraft()),
  });
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    locationServiceProvider.overrideWithValue(const _DeniedLocationService()),
    currentUserKeyProvider.overrideWithValue('host@example.com'),
    sharedPreferencesProvider.overrideWithValue(prefs),
    listingTypesProvider.overrideWith((ref) async => [_type()]),
    amenitiesProvider.overrideWith((ref) async => const []),
    listingFormConfigProvider.overrideWith((ref, id) async => _config()),
    listingRepositoryProvider.overrideWithValue(repo),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(theme: AppTheme.light, home: const AddListingScreen()),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.byKey(const Key('draft-continue')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return repo;
}

void main() {
  testWidgets('Publishing twice does not create two listings', (tester) async {
    final repo = _FakeRepo();
    final completer = Completer<Result<ListingDetail>>();
    repo.onCreate = (_) => completer.future;
    repo.onUpdate = (_, __) async => Success(_detail('existing'));
    repo.onUpload = (_, __) async => const Success([]);
    await _pump(tester, repo);

    final submit = find.byKey(const Key('wizard-continue'));
    await tester.tap(submit);
    await tester.pump();
    await tester.tap(submit, warnIfMissed: false);
    await tester.pump();
    expect(repo.createCalls, 1);
    expect(repo.createParams.single.idempotencyKey, isNotNull);

    completer.complete(const Err(Failure(type: FailureType.network, message: 'offline')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('Network retry reuses the same idempotency key', (tester) async {
    final repo = _FakeRepo();
    repo.onCreate = (_) async =>
        const Err(Failure(type: FailureType.network, message: 'no network'));
    repo.onUpdate = (_, __) async => Success(_detail('existing'));
    repo.onUpload = (_, __) async => const Success([]);
    await _pump(tester, repo);
    final submit = find.byKey(const Key('wizard-continue'));

    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(submit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(repo.createCalls, 2);
    expect(repo.createParams[0].idempotencyKey, isNotNull);
    expect(repo.createParams[0].idempotencyKey, repo.createParams[1].idempotencyKey);
  });

  testWidgets('Edited retry after conflict updates existing listing instead of creating another', (tester) async {
    final repo = _FakeRepo();
    repo.onCreate = (_) async =>
        const Err(Failure(type: FailureType.conflict, message: 'different request', statusCode: 409));
    repo.onUpdate = (id, _) async => Success(_detail(id));
    repo.onUpload = (_, __) async => const Err(Failure(type: FailureType.network, message: 'upload fail'));
    await _pump(tester, repo);
    // First run creates a key, then expose the matching existing listing to recovery.
    repo.myListingsItems.add(_summary('existing-id', 'placeholder'));
    await tester.tap(find.byKey(const Key('wizard-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Retry after an error uses the same key and now finds it in host listings.
    final key = repo.createParams.first.idempotencyKey!;
    repo.myListingsItems
      ..clear()
      ..add(_summary('existing-id', key));
    await tester.tap(find.byKey(const Key('wizard-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(repo.createCalls, 2);
    expect(repo.updateCalls, 1);
    expect(repo.updateIds.single, 'existing-id');
    expect(repo.uploadIds, ['existing-id']);
  });

  testWidgets('Photo upload failure retries on the same created listing', (tester) async {
    final repo = _FakeRepo();
    repo.onCreate = (_) async => Success(_detail('new-id'));
    repo.onUpdate = (_, __) async => Success(_detail('new-id'));
    repo.onUpload = (_, __) async => const Err(Failure(type: FailureType.server, message: 'upload failed'));
    await _pump(tester, repo);

    await tester.tap(find.byKey(const Key('wizard-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Retry upload'), findsOneWidget);
    await tester.tap(find.text('Retry upload'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(repo.createCalls, 1);
    expect(repo.uploadIds, ['new-id', 'new-id']);
  });
}
