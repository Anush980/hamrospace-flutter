import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

class BookingSummary {
  const BookingSummary({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.status,
    required this.bookingFeeStatus,
    this.listingSlug,
    this.listingAddress,
    this.listingLatitude,
    this.listingLongitude,
    this.monthlyRent,
    this.bookingFeeAmount,
    this.moveInDate,
    this.checkedInAt,
    this.createdAt,
    this.paymentMethod,
    this.ownerName,
    this.ownerPhone,
    this.ownerWhatsapp,
    this.guestWhatsapp,
    this.offeredPrice,
    this.counterPrice,
    this.listingNegotiable = false,
    this.pricingType,
    this.totalPrice,
    this.amountDueAtCheckIn,
    this.numberOfNights,
    this.bookingFeePaidAt,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String? listingSlug;
  final String? listingAddress;
  final double? listingLatitude;
  final double? listingLongitude;
  final num? monthlyRent;
  final num? bookingFeeAmount;
  final DateTime? moveInDate;
  final BookingStatus status;
  final BookingFeeStatus bookingFeeStatus;
  final DateTime? checkedInAt;
  final DateTime? createdAt;
  final PaymentMethod? paymentMethod;
  final String? ownerName;
  final String? ownerPhone;
  final String? ownerWhatsapp;
  final String? guestWhatsapp;
  final num? offeredPrice;
  final num? counterPrice;
  final bool listingNegotiable;
  final PricingType? pricingType;
  final num? totalPrice;
  final num? amountDueAtCheckIn;
  final int? numberOfNights;
  final DateTime? bookingFeePaidAt;
}

class BookingDetail {
  const BookingDetail({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.guestId,
    required this.status,
    required this.bookingFeeStatus,
    this.listingAddress,
    this.listingLatitude,
    this.listingLongitude,
    this.monthlyRent,
    this.bookingFeeAmount,
    this.guestName,
    this.guestEmail,
    this.guestPhone,
    this.numberOfGuests,
    this.moveInDate,
    this.refundAmount,
    this.hostPayoutAmount,
    this.guestRefundStatus = SettlementStatus.none,
    this.hostPayoutStatus = SettlementStatus.none,
    this.settlementRule,
    this.guestRefundReference,
    this.hostPayoutReference,
    this.settlementNote,
    this.guestRefundedAt,
    this.hostPaidAt,
    this.cancellationReason,
    this.cancelledAt,
    this.checkedInAt,
    this.notes,
    this.createdAt,
    this.updatedAt,
    this.paymentMethod,
    this.ownerName,
    this.ownerPhone,
    this.ownerWhatsapp,
    this.guestWhatsapp,
    this.offeredPrice,
    this.counterPrice,
    this.listingNegotiable = false,
    this.pricingType,
    this.totalPrice,
    this.platformFeeAmount,
    this.ownerCreditAmount,
    this.amountDueAtCheckIn,
    this.securityDepositAmount,
    this.numberOfNights,
    this.bookingFeePaidAt,
    this.houseRulesAccepted,
    this.acceptedAt,
    this.paymentDueAt,
    this.canReview = false,
    this.reviewId,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String? listingAddress;
  final double? listingLatitude;
  final double? listingLongitude;
  final num? monthlyRent;
  final num? bookingFeeAmount;
  final String guestId;
  final String? guestName;
  final String? guestEmail;
  final String? guestPhone;
  final int? numberOfGuests;
  final DateTime? moveInDate;
  final BookingStatus status;
  final BookingFeeStatus bookingFeeStatus;
  final num? refundAmount;
  final num? hostPayoutAmount;
  final SettlementStatus guestRefundStatus;
  final SettlementStatus hostPayoutStatus;
  final String? settlementRule;
  final String? guestRefundReference;
  final String? hostPayoutReference;
  final String? settlementNote;
  final DateTime? guestRefundedAt;
  final DateTime? hostPaidAt;
  final String? cancellationReason;
  final DateTime? cancelledAt;
  final DateTime? checkedInAt;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final PaymentMethod? paymentMethod;

  // Newest API
  final String? ownerName;
  final String? ownerPhone;
  final String? ownerWhatsapp;
  final String? guestWhatsapp;
  final num? offeredPrice;
  final num? counterPrice;
  final bool listingNegotiable;
  final PricingType? pricingType;
  final num? totalPrice;
  final num? platformFeeAmount;
  final num? ownerCreditAmount;
  final num? amountDueAtCheckIn;
  final num? securityDepositAmount;
  final int? numberOfNights;
  final DateTime? bookingFeePaidAt;
  final bool? houseRulesAccepted;
  final DateTime? acceptedAt;
  final DateTime? paymentDueAt;
  final bool canReview;
  final String? reviewId;

  BookingDetail copyWith({
    BookingStatus? status,
    BookingFeeStatus? bookingFeeStatus,
    String? cancellationReason,
    DateTime? cancelledAt,
    DateTime? checkedInAt,
    DateTime? acceptedAt,
    DateTime? paymentDueAt,
    DateTime? bookingFeePaidAt,
    PaymentMethod? paymentMethod,
    num? bookingFeeAmount,
    bool? canReview,
  }) =>
      BookingDetail(
        id: id,
        listingId: listingId,
        listingTitle: listingTitle,
        listingAddress: listingAddress,
        listingLatitude: listingLatitude,
        listingLongitude: listingLongitude,
        monthlyRent: monthlyRent,
        bookingFeeAmount: bookingFeeAmount ?? this.bookingFeeAmount,
        guestId: guestId,
        guestName: guestName,
        guestEmail: guestEmail,
        guestPhone: guestPhone,
        numberOfGuests: numberOfGuests,
        moveInDate: moveInDate,
        status: status ?? this.status,
        bookingFeeStatus: bookingFeeStatus ?? this.bookingFeeStatus,
        refundAmount: refundAmount,
        hostPayoutAmount: hostPayoutAmount,
        guestRefundStatus: guestRefundStatus,
        hostPayoutStatus: hostPayoutStatus,
        settlementRule: settlementRule,
        guestRefundReference: guestRefundReference,
        hostPayoutReference: hostPayoutReference,
        settlementNote: settlementNote,
        guestRefundedAt: guestRefundedAt,
        hostPaidAt: hostPaidAt,
        cancellationReason: cancellationReason ?? this.cancellationReason,
        cancelledAt: cancelledAt ?? this.cancelledAt,
        checkedInAt: checkedInAt ?? this.checkedInAt,
        notes: notes,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        paymentMethod: paymentMethod ?? this.paymentMethod,
        ownerName: ownerName,
        ownerPhone: ownerPhone,
        ownerWhatsapp: ownerWhatsapp,
        guestWhatsapp: guestWhatsapp,
        offeredPrice: offeredPrice,
        counterPrice: counterPrice,
        listingNegotiable: listingNegotiable,
        pricingType: pricingType,
        totalPrice: totalPrice,
        platformFeeAmount: platformFeeAmount,
        ownerCreditAmount: ownerCreditAmount,
        amountDueAtCheckIn: amountDueAtCheckIn,
        securityDepositAmount: securityDepositAmount,
        numberOfNights: numberOfNights,
        bookingFeePaidAt: bookingFeePaidAt ?? this.bookingFeePaidAt,
        houseRulesAccepted: houseRulesAccepted,
        acceptedAt: acceptedAt ?? this.acceptedAt,
        paymentDueAt: paymentDueAt ?? this.paymentDueAt,
        canReview: canReview ?? this.canReview,
        reviewId: reviewId,
      );
}

/// POST /bookings/create
class BookingCreateParams {
  const BookingCreateParams({
    required this.listingId,
    required this.moveInDate,
    this.numberOfGuests,
    this.notes,
    this.numberOfNights,
    this.houseRulesAccepted,
    this.paymentMethod,
    this.offeredPrice,
  });

  final String listingId;
  final DateTime moveInDate;
  final int? numberOfGuests; // min 1
  final String? notes; // max 500 chars
  final int? numberOfNights; // min 1 (nightly listings)
  final bool? houseRulesAccepted;
  final PaymentMethod? paymentMethod;
  final num? offeredPrice;
}

class CancellationPreview {
  const CancellationPreview({
    required this.paidOnline,
    required this.paidAmount,
    required this.guestRefundAmount,
    required this.hostPayoutAmount,
    required this.refundPercent,
    required this.policyCode,
    required this.message,
  });

  final bool paidOnline;
  final num paidAmount;
  final num guestRefundAmount;
  final num hostPayoutAmount;
  final int refundPercent;
  final String policyCode;
  final String message;
}

class AdminSettlement {
  const AdminSettlement({
    required this.bookingId,
    required this.listingTitle,
    required this.bookingStatus,
    required this.bookingFeeStatus,
    required this.paidAmount,
    required this.guestRefundAmount,
    required this.hostPayoutAmount,
    required this.guestRefundStatus,
    required this.hostPayoutStatus,
    this.listingId,
    this.guestId,
    this.guestName,
    this.guestPhone,
    this.guestEmail,
    this.hostId,
    this.hostName,
    this.hostPhone,
    this.hostPayoutKhaltiNumber,
    this.hostPayoutAccountDetails,
    this.paymentMethod,
    this.settlementRule,
    this.guestRefundReference,
    this.hostPayoutReference,
    this.settlementNote,
    this.guestRefundedAt,
    this.hostPaidAt,
    this.moveInDate,
    this.createdAt,
  });

  final String bookingId;
  final String? listingId;
  final String listingTitle;
  final String? guestId;
  final String? guestName;
  final String? guestPhone;
  final String? guestEmail;
  final String? hostId;
  final String? hostName;
  final String? hostPhone;
  final String? hostPayoutKhaltiNumber;
  final String? hostPayoutAccountDetails;
  final BookingStatus bookingStatus;
  final BookingFeeStatus bookingFeeStatus;
  final PaymentMethod? paymentMethod;
  final num paidAmount;
  final num guestRefundAmount;
  final num hostPayoutAmount;
  final SettlementStatus guestRefundStatus;
  final SettlementStatus hostPayoutStatus;
  final String? settlementRule;
  final String? guestRefundReference;
  final String? hostPayoutReference;
  final String? settlementNote;
  final DateTime? guestRefundedAt;
  final DateTime? hostPaidAt;
  final DateTime? moveInDate;
  final DateTime? createdAt;
}

class BookingFilter {
  const BookingFilter({this.keyword, this.bookingFeeStatus, this.bookingStatus, this.paymentMethod});
  static const empty = BookingFilter();

  final String? keyword;
  final BookingFeeStatus? bookingFeeStatus;
  final BookingStatus? bookingStatus;
  final PaymentMethod? paymentMethod;
}

/// Result of POST /bookings/{id}/payments/initiate: open [redirectUrl] to pay.
class PaymentInitiation {
  const PaymentInitiation({
    required this.paymentId,
    required this.bookingId,
    required this.gateway,
    required this.status,
    this.amount,
    this.currency,
    this.redirectUrl,
    this.expiresAt,
  });
  final String paymentId;
  final String bookingId;
  final PaymentGateway gateway;
  final PaymentStatus status;
  final num? amount;
  final String? currency;
  final String? redirectUrl;
  final DateTime? expiresAt;
}

/// Result of POST /payments/{id}/verify.
class PaymentVerification {
  const PaymentVerification({
    required this.paymentId,
    required this.bookingId,
    required this.status,
    this.bookingStatus,
    this.bookingFeeStatus,
    this.amount,
    this.currency,
    this.gatewayReference,
    this.paidAt,
    this.message,
  });
  final String paymentId;
  final String bookingId;
  final PaymentStatus status;
  final BookingStatus? bookingStatus;
  final BookingFeeStatus? bookingFeeStatus;
  final num? amount;
  final String? currency;
  final String? gatewayReference;
  final DateTime? paidAt;
  final String? message;

  bool get isPaid => status == PaymentStatus.success;
}
