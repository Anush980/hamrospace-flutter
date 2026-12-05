import 'package:hamrospace/core/utils/enum_codec.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

class BookingModel {
  const BookingModel._();

  static BookingStatus _status(Object? raw) =>
      enumFromApi(BookingStatus.values, raw, fallback: BookingStatus.requested);

  static BookingFeeStatus _fee(Object? raw) =>
      enumFromApi(BookingFeeStatus.values, raw, fallback: BookingFeeStatus.pending);

  static BookingSummary summaryFromJson(Object? raw) {
    final j = asJson(raw);
    return BookingSummary(
      id: '${j['id']}',
      listingId: '${j['listingId']}',
      listingTitle: '${j['listingTitle'] ?? ''}',
      listingSlug: j['listingSlug'] as String?,
      monthlyRent: asDouble(j['monthlyRent']),
      bookingFeeAmount: asDouble(j['bookingFeeAmount']),
      moveInDate: asDate(j['moveInDate']),
      status: _status(j['status']),
      bookingFeeStatus: _fee(j['bookingFeeStatus']),
      checkedInAt: asDate(j['checkedInAt']),
      createdAt: asDate(j['createdAt']),
      paymentMethod: enumFromApiOrNull(PaymentMethod.values, j['paymentMethod']),
      pricingType: enumFromApiOrNull(PricingType.values, j['pricingType']),
      totalPrice: asDouble(j['totalPrice']),
      amountDueAtCheckIn: asDouble(j['amountDueAtCheckIn']),
      numberOfNights: asInt(j['numberOfNights']),
      bookingFeePaidAt: asDate(j['bookingFeePaidAt']),
    );
  }

  static BookingDetail detailFromJson(Object? raw) {
    final j = asJson(raw);
    return BookingDetail(
      id: '${j['id']}',
      listingId: '${j['listingId']}',
      listingTitle: '${j['listingTitle'] ?? ''}',
      listingAddress: j['listingAddress'] as String?,
      monthlyRent: asDouble(j['monthlyRent']),
      bookingFeeAmount: asDouble(j['bookingFeeAmount']),
      guestId: '${j['guestId']}',
      guestName: j['guestName'] as String?,
      guestEmail: j['guestEmail'] as String?,
      numberOfGuests: asInt(j['numberOfGuests']),
      moveInDate: asDate(j['moveInDate']),
      status: _status(j['status']),
      bookingFeeStatus: _fee(j['bookingFeeStatus']),
      refundAmount: asDouble(j['refundAmount']),
      cancellationReason: j['cancellationReason'] as String?,
      cancelledAt: asDate(j['cancelledAt']),
      checkedInAt: asDate(j['checkedInAt']),
      notes: j['notes'] as String?,
      createdAt: asDate(j['createdAt']),
      updatedAt: asDate(j['updatedAt']),
      paymentMethod: enumFromApiOrNull(PaymentMethod.values, j['paymentMethod']),
      ownerName: j['ownerName'] as String?,
      ownerPhone: j['ownerPhone'] as String?,
      pricingType: enumFromApiOrNull(PricingType.values, j['pricingType']),
      totalPrice: asDouble(j['totalPrice']),
      platformFeeAmount: asDouble(j['platformFeeAmount']),
      ownerCreditAmount: asDouble(j['ownerCreditAmount']),
      amountDueAtCheckIn: asDouble(j['amountDueAtCheckIn']),
      numberOfNights: asInt(j['numberOfNights']),
      bookingFeePaidAt: asDate(j['bookingFeePaidAt']),
      houseRulesAccepted: j['houseRulesAccepted'] as bool?,
      acceptedAt: asDate(j['acceptedAt']),
      paymentDueAt: asDate(j['paymentDueAt']),
      canReview: j['canReview'] == true,
      reviewId: j['reviewId'] == null ? null : '${j['reviewId']}',
    );
  }

  static PaymentInitiation initiationFromJson(Object? raw) {
    final j = asJson(raw);
    return PaymentInitiation(
      paymentId: '${j['paymentId']}',
      bookingId: '${j['bookingId']}',
      gateway: enumFromApi(PaymentGateway.values, j['gateway'], fallback: PaymentGateway.khalti),
      status: enumFromApi(PaymentStatus.values, j['status'], fallback: PaymentStatus.initiated),
      amount: asDouble(j['amount']),
      currency: j['currency'] as String?,
      redirectUrl: j['redirectUrl'] as String?,
      expiresAt: asDate(j['expiresAt']),
    );
  }

  static PaymentVerification verificationFromJson(Object? raw) {
    final j = asJson(raw);
    return PaymentVerification(
      paymentId: '${j['paymentId']}',
      bookingId: '${j['bookingId']}',
      status: enumFromApi(PaymentStatus.values, j['status'], fallback: PaymentStatus.pending),
      bookingStatus: enumFromApiOrNull(BookingStatus.values, j['bookingStatus']),
      bookingFeeStatus: enumFromApiOrNull(BookingFeeStatus.values, j['bookingFeeStatus']),
      amount: asDouble(j['amount']),
      currency: j['currency'] as String?,
      gatewayReference: j['gatewayReference'] as String?,
      paidAt: asDate(j['paidAt']),
      message: j['message'] as String?,
    );
  }

  static Map<String, dynamic> createToJson(BookingCreateParams p) => cleanBody({
        'listingId': p.listingId,
        'moveInDate': toApiDateTime(p.moveInDate),
        'numberOfGuests': p.numberOfGuests,
        'notes': (p.notes == null || p.notes!.trim().isEmpty) ? null : p.notes!.trim(),
        'numberOfNights': p.numberOfNights,
        'houseRulesAccepted': p.houseRulesAccepted,
      });

  static Map<String, dynamic> filterToQuery(BookingFilter f) => cleanQuery({
        'keyword': f.keyword,
        'bookingFeeStatus': f.bookingFeeStatus == null ? null : enumToApi(f.bookingFeeStatus!),
        'bookingStatus': f.bookingStatus == null ? null : enumToApi(f.bookingStatus!),
        'paymentMethod': f.paymentMethod == null ? null : enumToApi(f.paymentMethod!),
      });
}
