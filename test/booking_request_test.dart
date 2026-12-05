import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/booking/data/models/booking_model.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';

void main() {
  test('toApiDateTime keeps the picked calendar day and adds a UTC suffix', () {
    expect(
      toApiDateTime(DateTime(2026, 12, 4)),
      '2026-12-04T00:00:00Z',
    );
    expect(
      toApiDateTime(DateTime(2026, 12, 4, 11)),
      '2026-12-04T11:00:00Z',
    );
  });

  test('booking requests send moveInDate as a UTC instant', () {
    final json = BookingModel.createToJson(BookingCreateParams(
      listingId: 'listing-1',
      moveInDate: DateTime(2026, 12, 4),
      numberOfGuests: 1,
      numberOfNights: 1,
      houseRulesAccepted: true,
    ));

    expect(json['moveInDate'], '2026-12-04T00:00:00Z');
  });
}
