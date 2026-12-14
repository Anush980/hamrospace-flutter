import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.onTap,
    this.onPay,
    this.onCallHost,
    this.onNavigate,
    this.onCallGuest,
    this.onMessageGuest,
    this.callingHost = false,
    this.navigating = false,
    this.callingGuest = false,
    this.messagingGuest = false,
    this.showPayAction = true,
    this.isHost = false,
  });
  final BookingSummary booking;
  final VoidCallback? onTap;
  final VoidCallback? onPay;
  final VoidCallback? onCallHost;
  final VoidCallback? onNavigate;
  final VoidCallback? onCallGuest;
  final VoidCallback? onMessageGuest;
  final bool callingHost;
  final bool navigating;
  final bool callingGuest;
  final bool messagingGuest;
  final bool showPayAction;
  final bool isHost;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final canPay = showPayAction &&
        booking.status == BookingStatus.accepted &&
        booking.bookingFeeStatus == BookingFeeStatus.pending;
    final waitingPayment = !showPayAction &&
        booking.status == BookingStatus.accepted &&
        booking.bookingFeeStatus == BookingFeeStatus.pending;
    final showGuestQuickActions = !isHost &&
        booking.status.unlocksLocation &&
        booking.status.isActive &&
        (onCallHost != null || onNavigate != null);
    final showHostQuickActions = isHost &&
        booking.status.unlocksLocation &&
        booking.status.isActive &&
        (onCallGuest != null || onMessageGuest != null);
    final ownerPhone = (booking.ownerPhone ?? '').trim();
    final ownerName = (booking.ownerName ?? '').trim();

    final status = _statusPresentation(booking.status, booking.bookingFeeStatus,
        isHost: isHost);

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.listingTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            booking.moveInDate != null
                                ? 'Move-in ${formatDate(booking.moveInDate!)}'
                                : 'Move-in date not set',
                            style: t.bodySmall?.copyWith(color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (booking.monthlyRent != null)
                      Text(
                        '${formatRs(booking.monthlyRent!)}${booking.pricingType?.unit ?? '/mo'}',
                        style: t.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: p.ink,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: status.color(p),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status.label,
                        style: t.bodySmall?.copyWith(
                          color: status.color(p),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _ProgressBar(
                    status: booking.status,
                    feeStatus: booking.bookingFeeStatus,
                    isHost: isHost),
                const SizedBox(height: 14),
                if (canPay) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Choose a payment method',
                          style: t.bodySmall?.copyWith(color: p.body),
                        ),
                      ),
                      FilledButton(
                        onPressed: onPay ?? onTap,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Confirm booking'),
                      ),
                    ],
                  ),
                ] else if (waitingPayment) ...[
                  Row(
                    children: [
                      Icon(Icons.hourglass_top_rounded,
                          size: 16, color: p.muted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Waiting for the guest to confirm payment.',
                          style: t.bodySmall?.copyWith(color: p.muted),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          status.hint,
                          style: t.bodySmall?.copyWith(color: p.muted),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        canPay
                            ? 'Confirm'
                            : (booking.status.isActive
                                ? 'View details'
                                : 'View'),
                        style: t.labelMedium?.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded,
                          size: 18, color: p.muted),
                    ],
                  ),
                ],
                if (showGuestQuickActions) ...[
                  const SizedBox(height: 12),
                  if (ownerPhone.isNotEmpty || ownerName.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(Icons.call_outlined, size: 15, color: p.muted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            [
                              if (ownerName.isNotEmpty) ownerName,
                              if (ownerPhone.isNotEmpty) ownerPhone,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(
                              color: p.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      if (onCallHost != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: callingHost ? null : onCallHost,
                            icon: callingHost
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.call_rounded, size: 17),
                            label: const Text('Call host'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                      if (onCallHost != null && onNavigate != null)
                        const SizedBox(width: 10),
                      if (onNavigate != null)
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: navigating ? null : onNavigate,
                            icon: navigating
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: p.surface,
                                    ),
                                  )
                                : const Icon(Icons.navigation_rounded,
                                    size: 17),
                            label: const Text('Navigate'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              backgroundColor: p.ink,
                              foregroundColor: p.surface,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (showHostQuickActions) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (onCallGuest != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: callingGuest ? null : onCallGuest,
                            icon: callingGuest
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.call_rounded, size: 17),
                            label: const Text('Call guest'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                      if (onCallGuest != null && onMessageGuest != null)
                        const SizedBox(width: 10),
                      if (onMessageGuest != null)
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: messagingGuest ? null : onMessageGuest,
                            icon: messagingGuest
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: p.surface,
                                    ),
                                  )
                                : const Icon(Icons.chat_bubble_rounded,
                                    size: 17),
                            label: const Text('Message guest'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              backgroundColor: p.ink,
                              foregroundColor: p.surface,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPresentation {
  const _StatusPresentation(this.label, this.hint, this._tone);
  final String label;
  final String hint;
  final BookingTone _tone;

  Color color(AppPalette p) => switch (_tone) {
        BookingTone.positive => p.verified,
        BookingTone.negative => p.error,
        BookingTone.neutral => p.muted,
      };
}

_StatusPresentation _statusPresentation(
    BookingStatus status, BookingFeeStatus fee,
    {required bool isHost}) {
  return switch (status) {
    BookingStatus.requested || BookingStatus.pending => _StatusPresentation(
        isHost ? 'New request' : 'Waiting for host',
        isHost
            ? 'Guest is waiting for your response.'
            : 'Your request has been sent.',
        BookingTone.neutral),
    BookingStatus.accepted => _StatusPresentation(
        isHost ? 'Accepted · Waiting for guest' : 'Accepted. Confirm your booking',
        isHost
            ? 'Waiting for the guest to confirm payment.'
            : 'Choose a payment method to confirm your booking.',
        isHost ? BookingTone.neutral : BookingTone.positive),
    BookingStatus.paid ||
    BookingStatus.confirmed =>
      fee == BookingFeeStatus.notRequired
          ? _StatusPresentation(
              'Confirmed',
              isHost
                  ? 'Booking confirmed. Cash on door.'
                  : 'Booking confirmed. Contact details unlocked.',
              BookingTone.positive)
          : _StatusPresentation(
              isHost ? 'Paid (confirmed)' : 'Confirmed (fee paid)',
              isHost
                  ? 'Booking fee paid. Guest is confirmed.'
                  : 'Booking fee paid. You are confirmed.',
              BookingTone.positive),
    BookingStatus.checkedIn => const _StatusPresentation(
        'Checked in', 'Stay is currently active.', BookingTone.positive),
    BookingStatus.completed => const _StatusPresentation(
        'Checked out', 'Stay checked out.', BookingTone.positive),
    BookingStatus.rejected => const _StatusPresentation(
        'Declined', 'This request was declined.', BookingTone.negative),
    BookingStatus.cancelled => const _StatusPresentation(
        'Cancelled', 'This booking was cancelled.', BookingTone.negative),
    BookingStatus.expired => const _StatusPresentation(
        'Expired', 'This request expired.', BookingTone.negative),
    BookingStatus.noShow => const _StatusPresentation(
        'No-show', 'Marked as no-show.', BookingTone.negative),
  };
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar(
      {required this.status, required this.feeStatus, required this.isHost});
  final BookingStatus status;
  final BookingFeeStatus feeStatus;
  final bool isHost;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;

    const step1 = true;
    final declined = status == BookingStatus.rejected ||
        status == BookingStatus.cancelled ||
        status == BookingStatus.expired ||
        status == BookingStatus.noShow;
    final step2 = !declined &&
        status != BookingStatus.requested &&
        status != BookingStatus.pending;
    final step3 = status == BookingStatus.paid ||
        status == BookingStatus.confirmed ||
        status == BookingStatus.checkedIn ||
        status == BookingStatus.completed;

    Widget dot(bool done, bool bad) {
      final color = bad ? p.error : (done ? p.verified : p.line);
      return Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
    }

    Widget line(bool done) => Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: done ? p.verified : p.line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );

    return Column(
      children: [
        Row(
          children: [
            dot(step1, false),
            line(step2),
            dot(step2, declined && !step2),
            line(step3),
            dot(step3, false),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text('Request sent',
                  style: t.bodySmall?.copyWith(fontSize: 11, color: p.muted)),
            ),
            Expanded(
              child: Text(
                status == BookingStatus.rejected
                    ? 'Declined'
                    : (status == BookingStatus.cancelled
                        ? 'Cancelled'
                        : (status == BookingStatus.expired
                            ? 'Expired'
                            : 'Host accepts')),
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(fontSize: 11, color: p.muted),
              ),
            ),
            Expanded(
              child: Text(isHost ? 'Guest pays' : 'You pay',
                  textAlign: TextAlign.right,
                  style: t.bodySmall?.copyWith(fontSize: 11, color: p.muted)),
            ),
          ],
        ),
      ],
    );
  }
}
