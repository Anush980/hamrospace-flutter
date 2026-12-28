import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/widgets/app_map.dart';
import 'package:hamrospace/features/booking/data/models/booking_model.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/presentation/screens/booking_detail_screen.dart';
import 'package:hamrospace/features/booking/presentation/utils/booking_actions.dart';
import 'package:hamrospace/features/booking/presentation/widgets/booking_card.dart';
import 'package:hamrospace/features/listing/presentation/screens/listing_map_screen.dart';

Map<String, dynamic> _confirmedBookingJson({String status = 'CONFIRMED'}) => {
      'id': 'f2818a30-075d-4aeb-8e6f-6b2bc9322926',
      'listingId': '825e21a9-1878-4cba-8830-45b270d52cb4',
      'listingTitle': '1BHK Flat near Traffic Chowk',
      'listingAddress': 'Traffic Chowk, Biratnagar-05, Morang',
      'listingLatitude': 26.4558,
      'listingLongitude': 87.2762,
      'ownerName': 'Ramesh Karki',
      'ownerPhone': '+977-9800000001',
      'pricingType': 'PER_MONTH',
      'totalPrice': 12000.00,
      'monthlyRent': 12000.00,
      'bookingFeeAmount': 0.00,
      'platformFeeAmount': 0.00,
      'ownerCreditAmount': 0.00,
      'amountDueAtCheckIn': 12000.00,
      'guestId': 'eb81e345-43fc-4c54-9de1-cf1f146fc027',
      'guestName': 'Sita Gurung',
      'guestEmail': 'sita@hamrospace.dev',
      'guestPhone': '+977-9800000002',
      'numberOfGuests': 1,
      'numberOfNights': 1,
      'moveInDate': '2026-12-14T00:00:00Z',
      'status': status,
      'bookingFeeStatus': 'NOT_REQUIRED',
      'bookingFeePaidAt': null,
      'paymentMethod': 'CASH',
      'houseRulesAccepted': true,
      'acceptedAt': '2026-12-12T18:31:55.274595Z',
      'paymentDueAt': null,
      'refundAmount': 0.00,
      'cancellationReason': null,
      'cancelledAt': null,
      'checkedInAt': null,
      'notes': null,
      'canReview': false,
      'reviewId': null,
      'createdAt': '2026-12-12T18:31:55.275567Z',
      'updatedAt': '2026-12-12T18:31:55.275567Z',
    };

void main() {
  test('detailFromJson parses confirmed booking contact and location fields', () {
    final detail = BookingModel.detailFromJson(_confirmedBookingJson());

    expect(detail.status, BookingStatus.confirmed);
    expect(detail.bookingFeeStatus, BookingFeeStatus.notRequired);
    expect(detail.paymentMethod, PaymentMethod.cash);
    expect(detail.ownerName, 'Ramesh Karki');
    expect(detail.ownerPhone, '+977-9800000001');
    expect(detail.guestName, 'Sita Gurung');
    expect(detail.guestEmail, 'sita@hamrospace.dev');
    expect(detail.guestPhone, '+977-9800000002');
    expect(detail.listingLatitude, 26.4558);
    expect(detail.listingLongitude, 87.2762);
  });

  testWidgets('guest sees host contact details and address on confirmed booking',
      (tester) async {
    final detail = BookingModel.detailFromJson(_confirmedBookingJson());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookingDetailProvider(detail.id).overrideWith((ref) async => detail),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: BookingDetailScreen(id: detail.id, asHost: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Host contact'), 300,
        scrollable: scrollable);
    expect(find.text('Host contact'), findsOneWidget);
    expect(find.text('Ramesh Karki'), findsOneWidget);
    // The number appears in the contact card and as the WhatsApp fallback row.
    expect(find.text('+977-9800000001'), findsWidgets);
    expect(find.text('Call host'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Traffic Chowk, Biratnagar-05, Morang'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Traffic Chowk, Biratnagar-05, Morang'), findsOneWidget);
    expect(find.text('Check-in reference'), findsNothing);
  });

  testWidgets('tapping booking map opens Google Maps directly without second screen',
      (tester) async {
    final launchedUrls = <String>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'launch' || call.method == 'launchUrl') {
        final args = call.arguments as Map?;
        final url = args?['url'] as String?;
        if (url != null) launchedUrls.add(url);
        return true;
      }
      if (call.method == 'canLaunch' || call.method == 'canLaunchUrl') {
        return true;
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    final detail = BookingModel.detailFromJson(_confirmedBookingJson());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookingDetailProvider(detail.id).overrideWith((ref) async => detail),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: BookingDetailScreen(id: detail.id, asHost: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byType(AppMap),
      300,
      scrollable: scrollable,
    );

    final mapInkWell = find.descendant(
      of: find.ancestor(
        of: find.byType(AppMap),
        matching: find.byType(Stack),
      ).first,
      matching: find.byType(InkWell),
    );
    await tester.tap(mapInkWell);
    await tester.pumpAndSettle();

    expect(find.byType(ListingMapScreen), findsNothing);
    expect(
      launchedUrls.any((u) => u.contains('26.4558') && u.contains('87.2762')),
      isTrue,
    );
  });

  test('summaryFromJson parses optional contact and location fields', () {
    final summary = BookingModel.summaryFromJson(_confirmedBookingJson());

    expect(summary.ownerName, 'Ramesh Karki');
    expect(summary.ownerPhone, '+977-9800000001');
    expect(summary.listingLatitude, 26.4558);
    expect(summary.listingLongitude, 87.2762);
  });

  testWidgets('BookingCard shows Call host and Navigate quick actions when unlocked',
      (tester) async {
    var called = false;
    var navigated = false;
    final confirmed = BookingModel.summaryFromJson(_confirmedBookingJson());
    final requested = BookingModel.summaryFromJson(
      _confirmedBookingJson(status: 'REQUESTED'),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Column(
            children: [
              BookingCard(
                booking: confirmed,
                onCallHost: () => called = true,
                onNavigate: () => navigated = true,
              ),
              BookingCard(
                booking: requested,
                onCallHost: () {},
                onNavigate: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Call host'), findsOneWidget);
    expect(find.text('Navigate'), findsOneWidget);
    expect(find.text('Ramesh Karki · +977-9800000001'), findsOneWidget);

    await tester.tap(find.text('Call host'));
    await tester.tap(find.text('Navigate'));
    expect(called, isTrue);
    expect(navigated, isTrue);
  });

  testWidgets('quick action helpers fall back to bookingDetailProvider when summary lacks phone or coords',
      (tester) async {
    final launchedUrls = <String>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'launch' || call.method == 'launchUrl') {
        final args = call.arguments as Map?;
        final url = args?['url'] as String?;
        if (url != null) launchedUrls.add(url);
        return true;
      }
      if (call.method == 'canLaunch' || call.method == 'canLaunchUrl') {
        return true;
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    final detail = BookingModel.detailFromJson(_confirmedBookingJson());
    final summaryJson = _confirmedBookingJson()
      ..remove('ownerPhone')
      ..remove('ownerName')
      ..remove('listingLatitude')
      ..remove('listingLongitude');
    final summary = BookingModel.summaryFromJson(summaryJson);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookingDetailProvider(detail.id).overrideWith((ref) async => detail),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => BookingCard(
                booking: summary,
                onCallHost: () => callBookingHost(
                  context,
                  ref,
                  bookingId: summary.id,
                  ownerPhone: summary.ownerPhone,
                ),
                onNavigate: () => navigateToBookingLocation(
                  context,
                  ref,
                  bookingId: summary.id,
                  listingId: summary.listingId,
                  latitude: summary.listingLatitude,
                  longitude: summary.listingLongitude,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Call host'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Navigate'));
    await tester.pumpAndSettle();

    expect(launchedUrls.any((u) => u == 'tel:+977-9800000001'), isTrue);
    expect(
      launchedUrls.any((u) => u.contains('26.4558') && u.contains('87.2762')),
      isTrue,
    );
  });

  testWidgets('host sees guest name, phone, and email on confirmed booking',
      (tester) async {
    final detail = BookingModel.detailFromJson(_confirmedBookingJson());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookingDetailProvider(detail.id).overrideWith((ref) async => detail),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: BookingDetailScreen(id: detail.id, asHost: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Guest contact'), 300,
        scrollable: scrollable);
    expect(find.text('Guest contact'), findsOneWidget);
    expect(find.text('Sita Gurung'), findsOneWidget);
    // The number appears in the contact card and as the WhatsApp fallback row.
    expect(find.text('+977-9800000002'), findsWidgets);
    expect(find.text('sita@hamrospace.dev'), findsOneWidget);
    expect(find.text('Call guest'), findsOneWidget);
    expect(find.byTooltip('Email guest'), findsOneWidget);
  });

  testWidgets('contact details stay hidden when booking is still requested',
      (tester) async {
    final detail =
        BookingModel.detailFromJson(_confirmedBookingJson(status: 'REQUESTED'));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookingDetailProvider(detail.id).overrideWith((ref) async => detail),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: BookingDetailScreen(id: detail.id, asHost: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Host contact'), findsNothing);
    expect(find.text('Ramesh Karki'), findsNothing);
    expect(find.text('+977-9800000001'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Location & contact'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Location & contact'), findsOneWidget);
  });
}
