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
      listingAddress: j['listingAddress'] as String?,
      listingLatitude: asDouble(j['listingLatitude']),
      listingLongitude: asDouble(j['listingLongitude']),
      monthlyRent: asDouble(j['monthlyRent']),
      bookingFeeAmount: asDouble(j['bookingFeeAmount']),
      moveInDate: asDate(j['moveInDate']),
      status: _status(j['status']),
      bookingFeeStatus: _fee(j['bookingFeeStatus']),
      checkedInAt: asDate(j['checkedInAt']),
      createdAt: asDate(j['createdAt']),
      paymentMethod: enumFromApiOrNull(PaymentMethod.values, j['paymentMethod']),
      ownerName: j['ownerName'] as String?,
      ownerPhone: j['ownerPhone'] as String?,
      ownerWhatsapp: j['ownerWhatsapp'] as String?,
      guestWhatsapp: j['guestWhatsapp'] as String?,
      offeredPrice: asDouble(j['offeredPrice']),
      counterPrice: asDouble(j['counterPrice']),
      listingNegotiable: j['listingNegotiable'] == true,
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
      listingLatitude: asDouble(j['listingLatitude']),
      listingLongitude: asDouble(j['listingLongitude']),
      monthlyRent: asDouble(j['monthlyRent']),
      bookingFeeAmount: asDouble(j['bookingFeeAmount']),
      guestId: '${j['guestId']}',
      guestName: j['guestName'] as String?,
      guestEmail: j['guestEmail'] as String?,
      guestPhone: j['guestPhone'] as String?,
      numberOfGuests: asInt(j['numberOfGuests']),
      moveInDate: asDate(j['moveInDate']),
      status: _status(j['status']),
      bookingFeeStatus: _fee(j['bookingFeeStatus']),
      refundAmount: asDouble(j['refundAmount']),
      hostPayoutAmount: asDouble(j['hostPayoutAmount']),
      guestRefundStatus: enumFromApi(SettlementStatus.values, j['guestRefundStatus'],
          fallback: SettlementStatus.none),
      hostPayoutStatus: enumFromApi(SettlementStatus.values, j['hostPayoutStatus'],
          fallback: SettlementStatus.none),
      settlementRule: j['settlementRule'] as String?,
      guestRefundReference: j['guestRefundReference'] as String?,
      hostPayoutReference: j['hostPayoutReference'] as String?,
      settlementNote: j['settlementNote'] as String?,
      guestRefundedAt: asDate(j['guestRefundedAt']),
      hostPaidAt: asDate(j['hostPaidAt']),
      cancellationReason: j['cancellationReason'] as String?,
      cancelledAt: asDate(j['cancelledAt']),
      checkedInAt: asDate(j['checkedInAt']),
      notes: (j['notes'] ?? j['message']) as String?,
      createdAt: asDate(j['createdAt']),
      updatedAt: asDate(j['updatedAt']),
      paymentMethod: enumFromApiOrNull(PaymentMethod.values, j['paymentMethod']),
      ownerName: j['ownerName'] as String?,
      ownerPhone: j['ownerPhone'] as String?,
      ownerWhatsapp: j['ownerWhatsapp'] as String?,
      guestWhatsapp: j['guestWhatsapp'] as String?,
      offeredPrice: asDouble(j['offeredPrice']),
      counterPrice: asDouble(j['counterPrice']),
      listingNegotiable: j['listingNegotiable'] == true,
      pricingType: enumFromApiOrNull(PricingType.values, j['pricingType']),
      totalPrice: asDouble(j['totalPrice']),
      platformFeeAmount: asDouble(j['platformFeeAmount']),
      ownerCreditAmount: asDouble(j['ownerCreditAmount']),
      amountDueAtCheckIn: asDouble(j['amountDueAtCheckIn']),
      securityDepositAmount: asDouble(j['securityDepositAmount']),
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
        'paymentMethod': p.paymentMethod == null ? null : enumToApi(p.paymentMethod!),
        'offeredPrice': p.offeredPrice,
      });

  static Map<String, dynamic> filterToQuery(BookingFilter f) => cleanQuery({
        'keyword': f.keyword,
        'bookingFeeStatus': f.bookingFeeStatus == null ? null : enumToApi(f.bookingFeeStatus!),
        'bookingStatus': f.bookingStatus == null ? null : enumToApi(f.bookingStatus!),
        'paymentMethod': f.paymentMethod == null ? null : enumToApi(f.paymentMethod!),
      });

  static CancellationPreview cancellationPreviewFromJson(Object? raw) {
    final j = asJson(raw);
    return CancellationPreview(
      paidOnline: j['paidOnline'] == true,
      paidAmount: asDouble(j['paidAmount']) ?? 0,
      guestRefundAmount: asDouble(j['guestRefundAmount']) ?? 0,
      hostPayoutAmount: asDouble(j['hostPayoutAmount']) ?? 0,
      refundPercent: asInt(j['refundPercent']) ?? 0,
      policyCode: '${j['policyCode'] ?? ''}',
      message: '${j['message'] ?? ''}',
    );
  }

  static AdminSettlement adminSettlementFromJson(Object? raw) {
    final j = asJson(raw);
    return AdminSettlement(
      bookingId: '${j['bookingId']}',
      listingId: j['listingId'] == null ? null : '${j['listingId']}',
      listingTitle: '${j['listingTitle'] ?? ''}',
      guestId: j['guestId'] == null ? null : '${j['guestId']}',
      guestName: j['guestName'] as String?,
      guestPhone: j['guestPhone'] as String?,
      guestEmail: j['guestEmail'] as String?,
      hostId: j['hostId'] == null ? null : '${j['hostId']}',
      hostName: j['hostName'] as String?,
      hostPhone: j['hostPhone'] as String?,
      hostPayoutKhaltiNumber: j['hostPayoutKhaltiNumber'] as String?,
      hostPayoutAccountDetails: j['hostPayoutAccountDetails'] as String?,
      bookingStatus: _status(j['bookingStatus']),
      bookingFeeStatus: _fee(j['bookingFeeStatus']),
      paymentMethod: enumFromApiOrNull(PaymentMethod.values, j['paymentMethod']),
      paidAmount: asDouble(j['paidAmount']) ?? 0,
      guestRefundAmount: asDouble(j['guestRefundAmount']) ?? 0,
      hostPayoutAmount: asDouble(j['hostPayoutAmount']) ?? 0,
      guestRefundStatus: enumFromApi(SettlementStatus.values, j['guestRefundStatus'],
          fallback: SettlementStatus.none),
      hostPayoutStatus: enumFromApi(SettlementStatus.values, j['hostPayoutStatus'],
          fallback: SettlementStatus.none),
      settlementRule: j['settlementRule'] as String?,
      guestRefundReference: j['guestRefundReference'] as String?,
      hostPayoutReference: j['hostPayoutReference'] as String?,
      settlementNote: j['settlementNote'] as String?,
      guestRefundedAt: asDate(j['guestRefundedAt']),
      hostPaidAt: asDate(j['hostPaidAt']),
      moveInDate: asDate(j['moveInDate']),
      createdAt: asDate(j['createdAt']),
    );
  }
}
