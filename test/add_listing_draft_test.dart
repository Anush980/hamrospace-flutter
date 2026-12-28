import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/features/amenity/presentation/providers/amenity_providers.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/data/listing_draft_store.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_metadata_providers.dart';
import 'package:hamrospace/features/listing/presentation/screens/add_listing_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DeniedLocationService extends LocationService {
  const _DeniedLocationService();
  @override
  Future<Result<GeoPoint>> currentLocation() async => const Err(
        Failure(type: FailureType.forbidden, message: 'Location denied'),
      );
}

ListingTypeInfo _type() => const ListingTypeInfo(
      id: 'house-id',
      code: 'HOUSE',
      name: 'House',
      allowedPurposes: [ListingPurpose.forRent, ListingPurpose.forSale],
      allowedBookingModes: [BookingMode.direct, BookingMode.request, BookingMode.inquiry],
    );

ListingFormConfig _config() => ListingFormConfig(
      listingType: _type(),
      specifications: const [],
      amenities: const [],
    );

Map<String, dynamic> _draft({
  String title = 'Saved draft title',
  String listingTypeId = 'house-id',
  int step = 0,
  List<String> photos = const [],
}) =>
    {
      'type': 'HOUSE',
      'listingTypeId': listingTypeId,
      'purpose': 'forRent',
      'space': 'entirePlace',
      'title': title,
      'titleEdited': true,
      'description': 'Saved description',
      'descriptionEdited': true,
      'step': step,
      'photos': photos,
      'amenities': <String>[],
      'specValues': <String, dynamic>{},
      'specTexts': <String, dynamic>{},
      'rules': <String>[],
      'customRules': <String>[],
    };

Future<void> _pump(
  WidgetTester tester, {
  required Map<String, Object> prefsValues,
  ListingDraftStore? store,
}) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    locationServiceProvider.overrideWithValue(const _DeniedLocationService()),
    currentUserKeyProvider.overrideWithValue('host@example.com'),
    sharedPreferencesProvider.overrideWithValue(prefs),
    listingTypesProvider.overrideWith((ref) async => [_type()]),
    amenitiesProvider.overrideWith((ref) async => const []),
    listingFormConfigProvider.overrideWith((ref, id) async => _config()),
    if (store != null) listingDraftStoreProvider.overrideWithValue(store),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(theme: AppTheme.light, home: const AddListingScreen()),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('Saved draft asks Continue draft or Start new and restores title',
      (tester) async {
    await _pump(tester, prefsValues: {
      'add_listing_draft_v3_host@example.com': jsonEncode(_draft(step: 5)),
    });
    expect(find.text('Saved draft'), findsOneWidget);
    expect(find.byKey(const Key('draft-continue')), findsOneWidget);
    expect(find.byKey(const Key('draft-start-new')), findsOneWidget);

    await tester.tap(find.byKey(const Key('draft-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('wizard-title-field')), findsOneWidget);
    final field = tester.widget<EditableText>(find.descendant(
      of: find.byKey(const Key('wizard-title-field')),
      matching: find.byType(EditableText),
    ));
    expect(field.controller.text, 'Saved draft title');
  });

  testWidgets('Start new confirms before deleting the saved draft', (tester) async {
    await _pump(tester, prefsValues: {
      'add_listing_draft_v3_host@example.com': jsonEncode(_draft()),
    });
    await tester.tap(find.byKey(const Key('draft-start-new')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Start a new listing?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('draft-delete')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('add_listing_draft_v3_host@example.com'), isNull);
  });

  testWidgets('Old unowned draft is discarded and not offered to current user', (tester) async {
    await _pump(tester, prefsValues: {
      'add_listing_draft_v2': jsonEncode(_draft()),
    });
    expect(find.text('Saved draft'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('add_listing_draft_v2'), isNull);
  });

  testWidgets('Draft belonging to another user is not resumed', (tester) async {
    await _pump(tester, prefsValues: {
      'add_listing_draft_v3_other@example.com': jsonEncode(_draft()),
    });
    expect(find.text('Saved draft'), findsNothing);
  });

  testWidgets('Missing photo in a saved draft renders safely', (tester) async {
    await _pump(tester, prefsValues: {
      'add_listing_draft_v3_host@example.com': jsonEncode(_draft(
        step: 4,
        photos: ['/definitely/not/here/photo.jpg'],
      )),
    });
    await tester.tap(find.byKey(const Key('draft-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
  });

  test('Discard deletes copied photos inside the user draft folder', () async {
    final temp = await Directory.systemTemp.createTemp('hamrospace_draft_test_');
    addTearDown(() async {
      if (await temp.exists()) await temp.delete(recursive: true);
    });
    final source = File('${temp.path}/source.jpg');
    await source.writeAsBytes([1, 2, 3]);
    final store = ListingDraftStore(directoryProvider: () async => temp);
    final copied = await store.copyPhoto('host@example.com', source.path);
    expect(copied, isNotNull);
    expect(await File(copied!).exists(), isTrue);
    await store.save('host@example.com', _draft(photos: [copied]));
    await store.discard('host@example.com');
    expect(await File(copied).exists(), isFalse);
  });

  testWidgets('Regenerate replaces edited title and description only on request', (tester) async {
    await _pump(tester, prefsValues: {
      'add_listing_draft_v3_host@example.com': jsonEncode(_draft(
        title: 'My own title',
        step: 5,
      )),
    });
    await tester.tap(find.byKey(const Key('draft-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final titleFinder = find.descendant(
      of: find.byKey(const Key('wizard-title-field')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(titleFinder).controller.text, 'My own title');
    expect(find.byKey(const Key('wizard-regenerate-text')), findsOneWidget);
    await tester.tap(find.byKey(const Key('wizard-regenerate-text')));
    await tester.pump();
    expect(tester.widget<EditableText>(titleFinder).controller.text, isNot('My own title'));
    expect(find.byKey(const Key('wizard-regenerate-text')), findsNothing);
  });


}
