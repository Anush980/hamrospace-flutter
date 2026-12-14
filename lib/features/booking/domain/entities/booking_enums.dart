/// Booking lifecycle (newest API):
/// REQUESTED -> host ACCEPTED (or REJECTED / EXPIRED) -> guest pays the booking fee -> PAID / CONFIRMED
/// -> CHECKED_IN -> COMPLETED. A booking can also be CANCELLED or marked NO_SHOW.
enum BookingStatus {
  requested,
  accepted,
  paid,
  pending,
  confirmed,
  checkedIn,
  completed,
  rejected,
  expired,
  cancelled,
  noShow,
}

enum BookingFeeStatus { pending, paid, notRequired, refundPending, refunded, forfeited }

enum SettlementStatus { none, pendingAdmin, completed }

extension SettlementStatusLabel on SettlementStatus {
  String get label => switch (this) {
        SettlementStatus.none => 'None',
        SettlementStatus.pendingAdmin => 'Pending admin transfer',
        SettlementStatus.completed => 'Transferred',
      };
}

enum PaymentMethod { esewa, khalti, bankTransfer, stripe, cash, other }

/// Gateways the backend can start a payment with.
enum PaymentGateway { khalti, esewa }

enum PaymentStatus { initiated, pending, success, failed, cancelled, expired }

extension BookingStatusX on BookingStatus {
  String get label => switch (this) {
        BookingStatus.requested => 'Requested',
        BookingStatus.accepted => 'Accepted',
        BookingStatus.paid => 'Paid',
        BookingStatus.pending => 'Pending',
        BookingStatus.confirmed => 'Confirmed',
        BookingStatus.checkedIn => 'Checked in',
        BookingStatus.completed => 'Completed',
        BookingStatus.rejected => 'Declined',
        BookingStatus.expired => 'Expired',
        BookingStatus.cancelled => 'Cancelled',
        BookingStatus.noShow => 'No-show',
      };

  /// Still in progress (shown under "Active").
  bool get isActive => switch (this) {
        BookingStatus.requested ||
        BookingStatus.accepted ||
        BookingStatus.paid ||
        BookingStatus.pending ||
        BookingStatus.confirmed ||
        BookingStatus.checkedIn =>
          true,
        _ => false,
      };

  /// Guests may cancel until they have checked in.
  bool get isCancellable => switch (this) {
        BookingStatus.requested ||
        BookingStatus.accepted ||
        BookingStatus.paid ||
        BookingStatus.pending ||
        BookingStatus.confirmed =>
          true,
        _ => false,
      };

  /// The exact address (and host contact) is shared once the booking fee is paid.
  bool get unlocksLocation => switch (this) {
        BookingStatus.paid || BookingStatus.confirmed || BookingStatus.checkedIn || BookingStatus.completed => true,
        _ => false,
      };

  /// Good news (green) vs bad news (red) vs neutral (grey).
  BookingTone get tone => switch (this) {
        BookingStatus.accepted ||
        BookingStatus.paid ||
        BookingStatus.confirmed ||
        BookingStatus.checkedIn ||
        BookingStatus.completed =>
          BookingTone.positive,
        BookingStatus.rejected || BookingStatus.expired || BookingStatus.cancelled || BookingStatus.noShow => BookingTone.negative,
        _ => BookingTone.neutral,
      };
}

enum BookingTone { positive, negative, neutral }

extension BookingFeeStatusLabel on BookingFeeStatus {
  String get label => switch (this) {
        BookingFeeStatus.pending => 'Fee due',
        BookingFeeStatus.paid => 'Fee paid',
        BookingFeeStatus.notRequired => 'Pay on door',
        BookingFeeStatus.refundPending => 'Refund pending',
        BookingFeeStatus.refunded => 'Refunded',
        BookingFeeStatus.forfeited => 'Fee forfeited',
      };
}

extension PaymentMethodLabel on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.esewa => 'eSewa',
        PaymentMethod.khalti => 'Khalti',
        PaymentMethod.bankTransfer => 'Bank transfer',
        PaymentMethod.stripe => 'Debit / credit card',
        PaymentMethod.cash => 'Cash on door',
        PaymentMethod.other => 'Other',
      };
}

extension PaymentGatewayLabel on PaymentGateway {
  String get label => this == PaymentGateway.khalti ? 'Khalti' : 'eSewa';
}
