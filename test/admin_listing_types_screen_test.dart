import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/features/admin/presentation/screens/admin_listing_types_screen.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_metadata_providers.dart';
import 'package:hamrospace/features/admin/presentation/providers/admin_providers.dart';

const _type = ListingTypeDefinition(
  id: 'type-1',
  code: 'ROOM',
  name: 'Room',
  allowedPurposes: [ListingPurpose.forRent],
);

const _spec = SpecificationDefinition(
  id: 'spec-1',
  code: 'bedrooms',
  name: 'Bedrooms',
  inputType: SpecInputType.number,
);

const _amenity = Amenity(id: 'amenity-1', name: 'WiFi');

void main() {
  testWidgets('admin metadata screen renders all tabs and linked metadata',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          adminListingTypesProvider.overrideWith((ref) async => [_type]),
          adminSpecificationsProvider.overrideWith((ref) async => [_spec]),
          adminAmenitiesProvider.overrideWith((ref) async => [_amenity]),
          adminListingTypeSpecificationsProvider.overrideWith(
            (ref, listingTypeId) async => const [
              ListingTypeSpecificationLink(
                id: 'link-1',
                listingTypeId: 'type-1',
                specificationId: 'spec-1',
                specificationCode: 'bedrooms',
                specificationName: 'Bedrooms',
                required: true,
                highlight: true,
                displayOrder: 2,
              ),
            ],
          ),
          adminListingTypeAmenitiesProvider.overrideWith(
            (ref, listingTypeId) async => const [
              ListingTypeAmenityLink(
                id: 'a-link-1',
                listingTypeId: 'type-1',
                amenityId: 'amenity-1',
                amenityName: 'WiFi',
                displayOrder: 1,
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AdminListingTypesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Types'), findsOneWidget);
    expect(find.text('Room'), findsOneWidget);

    await tester.tap(find.text('Specifications'));
    await tester.pumpAndSettle();
    expect(find.text('Bedrooms'), findsOneWidget);

    await tester.tap(find.text('Type specs'));
    await tester.pumpAndSettle();
    expect(find.text('REQUIRED'), findsOneWidget);

    await tester.tap(find.text('Type amenities'));
    await tester.pumpAndSettle();
    expect(find.text('WiFi'), findsWidgets);
  });
}
