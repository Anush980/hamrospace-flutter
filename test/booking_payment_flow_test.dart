import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/features/booking/data/models/booking_model.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/usecases/booking_usecases.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/presentation/screens/booking_detail_screen.dart';

Map<String, dynamic> _bookingJson({required String status, num? counterPrice}) => {
      'id': 'f2818a30-075d-4aeb-8e6f-6b2bc9322926',
      'listingId': '825e21a9-1878-4cba-8830-45b270d52cb4',
      'listingTitle': '1BHK Flat near Traffic Chowk',
      'ownerName': 'Ramesh Karki',
      'ownerPhone': '+977-9800000001',
      'pricingType': 'PER_MONTH',
      'totalPrice': 12000.00,
      'monthlyRent': 12000.00,
      'offeredPrice': 10000.00,
      if (counterPrice != null) 'counterPrice': counterPrice,
      'bookingFeeAmount': 0.00,
      'platformFeeAmount': 0.00,
      'ownerCreditAmount': 0.00,
      'amountDueAtCheckIn': 12000.00,
      'guestId': 'eb81e345-43fc-4c54-9de1-cf1f146fc027',
      'guestName': 'Sita Gurung',
      'numberOfGuests': 1,
      'moveInDate': '2026-12-14T00:00:00Z',
      'status': status,
      'bookingFeeStatus': 'NOT_REQUIRED',
      'paymentMethod': 'CASH',
      'notes': null,
      'canReview': false,
      'createdAt': '2026-12-12T18:31:55.275567Z',
      'updatedAt': '2026-12-12T18:31:55.275567Z',
    };

class _RecordingConfirmBooking extends ConfirmBooking {
  _RecordingConfirmBooking(this.onCall) : super(MockBookingRepository());

  final void Function(String) onCall;

  @override
  Future<Result<BookingDetail>> call(String id) async {
    onCall(id);
    return Success(BookingModel.detailFromJson(_bookingJson(status: 'CONFIRMED')));
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required String status,
  required bool asHost,
  num? counterPrice,
  ConfirmBooking? confirmBooking,
}) async {
  final detail = BookingModel.detailFromJson(
    _bookingJson(status: status, counterPrice: counterPrice),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bookingDetailProvider(detail.id).overrideWith((ref) async => detail),
        if (confirmBooking != null)
          confirmBookingProvider.overrideWithValue(confirmBooking),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: BookingDetailScreen(id: detail.id, asHost: asHost),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('pending request shows only the destructive Cancel Request action',
      (tester) async {
    await _pump(tester, status: 'REQUESTED', asHost: false);

    expect(find.text('Confirm Booking'), findsNothing);
    expect(find.text('Payment method'), findsNothing);
    expect(find.text('Cancel Request'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Cancel Request'),
    );
    expect(
      button.style?.backgroundColor?.resolve(<WidgetState>{}),
      const Color(0xFFD92D20),
    );
  });

  testWidgets('accepted booking unlocks the payment section with cash and Khalti',
      (tester) async {
    await _pump(tester, status: 'ACCEPTED', asHost: false);

    expect(find.text('Confirm your booking'), findsOneWidget);
    expect(find.text('Confirm Booking'), findsOneWidget);
    expect(find.text('Payment method'), findsOneWidget);
    expect(find.text('Cash on door'), findsOneWidget);
    expect(find.text('Khalti'), findsOneWidget);
    // Khalti is rendered but disabled while KHALTI_ENABLED is false.
    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('Unavailable right now'), findsOneWidget);
    expect(find.text('Cancel Request'), findsOneWidget);
  });

  testWidgets('host does not see the guest payment section', (tester) async {
    await _pump(tester, status: 'ACCEPTED', asHost: true);

    expect(find.text('Confirm Booking'), findsNothing);
    expect(find.text('Payment method'), findsNothing);
    expect(find.text('Reject booking'), findsOneWidget);
  });

  testWidgets('counter offer shows accept and the red Cancel Request together',
      (tester) async {
    await _pump(tester, status: 'REQUESTED', asHost: false, counterPrice: 9500);

    expect(find.widgetWithText(FilledButton, 'Accept Rs 9,500'), findsOneWidget);
    expect(find.text('Cancel Request'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirming with cash calls the confirm endpoint', (tester) async {
    String? confirmedId;
    final confirm = _RecordingConfirmBooking((id) => confirmedId = id);
    await _pump(
      tester,
      status: 'ACCEPTED',
      asHost: false,
      confirmBooking: confirm,
    );

    await tester.ensureVisible(find.text('Confirm Booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Booking'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm this booking?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm booking'));
    await tester.pumpAndSettle();

    expect(confirmedId, 'f2818a30-075d-4aeb-8e6f-6b2bc9322926');
  });
}
