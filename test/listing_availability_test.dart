import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/screens/listing_detail_screen.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/question/domain/entities/listing_question.dart';
import 'package:hamrospace/features/question/presentation/providers/question_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

ListingDetail _listing({
  bool available = true,
  bool active = true,
  ListingStatus status = ListingStatus.active,
  BookingMode bookingMode = BookingMode.direct,
}) =>
    ListingDetail(
      id: 'l-1',
      title: '1BHK Flat',
      description: 'Clean flat',
      rent: 12000,
      address: 'Biratnagar',
      latitude: 0,
      longitude: 0,
      status: status,
      pricingType: PricingType.perMonth,
      propertyType: PropertyType.flat,
      roomType: RoomType.entirePlace,
      available: available,
      active: active,
      bookingMode: bookingMode,
    );

class _UnauthedAuthController extends AuthController {
  @override
  AuthState build() => const AuthState.unauthenticated();
}

void main() {
  Future<void> pumpListing(WidgetTester tester, ListingDetail detail) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(_UnauthedAuthController.new),
          listingDetailProvider(detail.id).overrideWith((ref) async => detail),
          listingQuestionsProvider((listingId: detail.id, size: 5)).overrideWith(
            (ref) async => const PageResult<ListingQuestion>(
              items: [],
              page: 0,
              size: 5,
              totalElements: 0,
              totalPages: 0,
              hasNext: false,
              hasPrevious: false,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: ListingDetailScreen(id: detail.id),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('hides Book now when listing is unavailable', (tester) async {
    await pumpListing(tester, _listing(available: false));

    expect(find.text('Book now'), findsNothing);
    expect(find.text('Request to book'), findsNothing);
    expect(find.text('Not available'), findsOneWidget);
    expect(
      find.text('This place is not available for booking right now.'),
      findsWidgets,
    );
  });

  testWidgets('hides Book now when listing is rented or paused', (tester) async {
    await pumpListing(tester, _listing(status: ListingStatus.rented));

    expect(find.text('Book now'), findsNothing);
    expect(find.text('Request to book'), findsNothing);
    expect(find.text('Rented'), findsOneWidget);
  });

  testWidgets('shows Book now and Report listing button when available and active',
      (tester) async {
    await pumpListing(tester, _listing());

    expect(find.text('Book now'), findsOneWidget);
    expect(find.text('Not available'), findsNothing);
    expect(find.byIcon(Icons.flag_outlined), findsOneWidget);
  });
}
