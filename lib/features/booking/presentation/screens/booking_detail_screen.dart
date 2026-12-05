import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/maps_launcher.dart';
import 'package:hamrospace/core/utils/privacy.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_map.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/presentation/widgets/pay_booking_sheet.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/review/presentation/widgets/review_sheet.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Booking page. Guests see progress, pay the booking fee once the host accepts, and unlock the
/// exact address. Opened from "Booking requests" ([asHost]) it shows the host's actions instead.
class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({super.key, required this.id, this.asHost = false});
  final String id;
  final bool asHost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(bookingDetailProvider(id));
    return Scaffold(
      appBar: AppBar(title: Text(asHost ? 'Booking request' : 'Booking')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          failure: e is Failure
              ? e
              : const Failure(
                  type: FailureType.unknown,
                  message: 'Could not load this booking.'),
          onRetry: () => ref.invalidate(bookingDetailProvider(id)),
        ),
        data: (b) => RefreshIndicator(
          onRefresh: () async => ref.refresh(bookingDetailProvider(id).future),
          child: _Body(booking: b, asHost: asHost),
        ),
      ),
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.booking, required this.asHost});
  final BookingDetail booking;
  final bool asHost;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  bool _busy = false;

  BookingDetail get b => widget.booking;

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _refresh() {
    ref.invalidate(bookingDetailProvider(b.id));
    ref.invalidate(myBookingsProvider);
    ref.invalidate(incomingRequestsProvider);
  }

  /// Runs a booking action, then refreshes.
  Future<void> _run(
      Future<Result<BookingDetail>> Function() action, String done) async {
    setState(() => _busy = true);
    final result = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Success():
        _refresh();
        _snack(done);
      case Err(:final failure):
        _snack(failure.displayMessage);
    }
  }

  Future<String?> _askReason(String title, String action) => showDialog<String>(
        context: context,
        builder: (_) => _ReasonDialog(title: title, action: action),
      );

  Future<void> _cancel() async {
    final reason = await _askReason('Cancel this booking?', 'Cancel booking');
    if (reason == null) return;
    await _run(() => ref.read(cancelBookingProvider)(b.id, reason),
        'Booking cancelled.');
  }

  Future<void> _reject() async {
    final reason = await _askReason('Decline this request?', 'Decline');
    if (reason == null) return;
    await _run(() => ref.read(rejectBookingProvider)(b.id, reason),
        'Request declined.');
  }

  Future<void> _pay() async {
    final paid = await PayBookingSheet.show(context, b);
    if (paid == true && mounted) {
      _refresh();
      _snack('Payment received. The exact address is now unlocked.');
    }
  }

  Future<void> _review() async {
    final done = await ReviewSheet.show(context,
        bookingId: b.id, listingId: b.listingId, listingTitle: b.listingTitle);
    if (done == true && mounted) {
      _refresh();
      _snack('Thanks for your review!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;

    Widget row(String label, String? value, {bool bold = false}) => (value ==
                null ||
            value.isEmpty)
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  width: 130,
                  child: Text(label,
                      style: t.bodyMedium?.copyWith(color: p.muted))),
              Expanded(
                  child: Text(value,
                      style: t.bodyMedium?.copyWith(
                          color: p.ink,
                          fontWeight:
                              bold ? FontWeight.w800 : FontWeight.w600))),
            ]),
          );

    final tone = b.status.tone;
    final unit = b.pricingType?.unit;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(b.listingTitle, style: t.headlineMedium),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          tone == BookingTone.positive
              ? AppTag(b.status.label, verified: true)
              : tone == BookingTone.negative
                  ? AppTag(b.status.label,
                      color: p.primarySoftText, background: p.primarySoft)
                  : AppTag(b.status.label),
          AppTag(b.bookingFeeStatus.label),
        ]),
        const SizedBox(height: 16),

        // What is happening and what to do next
        if (widget.asHost) _hostStatus(p, t) else _guestStatus(p, t),

        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: p.line),
          ),
          child: Column(children: [
            if (widget.asHost) ...[
              row('Guest', b.guestName),
              row('Email', b.guestEmail),
            ],
            row('Move-in',
                b.moveInDate == null ? null : formatDate(b.moveInDate!)),
            row('Guests', b.numberOfGuests?.toString()),
            row('Nights', b.numberOfNights?.toString()),
            row(
                'Rent',
                b.monthlyRent == null
                    ? null
                    : '${formatRs(b.monthlyRent!)} ${unit ?? ''}'.trim()),
            row('Total price',
                b.totalPrice == null ? null : formatRs(b.totalPrice!)),
            row(
                'Booking fee',
                b.bookingFeeAmount == null
                    ? null
                    : formatRs(b.bookingFeeAmount!)),
            row(
                'Due at check-in',
                b.amountDueAtCheckIn == null
                    ? null
                    : formatRs(b.amountDueAtCheckIn!),
                bold: true),
            row(
                'Fee paid',
                b.bookingFeePaidAt == null
                    ? null
                    : formatDateTime(b.bookingFeePaidAt!)),
            row('Payment method', b.paymentMethod?.label),
            row('Refund',
                b.refundAmount == null ? null : formatRs(b.refundAmount!)),
            row('Checked in',
                b.checkedInAt == null ? null : formatDate(b.checkedInAt!)),
            row('Cancelled',
                b.cancelledAt == null ? null : formatDate(b.cancelledAt!)),
            row('Reason', b.cancellationReason),
            row('Note', b.notes),
            row('Requested',
                b.createdAt == null ? null : formatDate(b.createdAt!)),
          ]),
        ),
        const SizedBox(height: 16),
        _LocationSection(booking: b),
        const SizedBox(height: 20),
        AppButton(
          label: 'View place',
          variant: AppButtonVariant.secondary,
          onPressed: () => context.push(AppRoutes.listing(b.listingId)),
        ),
        ..._actions(),
      ],
    );
  }

  // ---------------- guest ----------------

  Widget _guestStatus(AppPalette p, TextTheme t) {
    Widget panel(IconData icon, String title, String text,
            {Color? bg, Color? fg, List<Widget> children = const []}) =>
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: bg ?? p.surfaceAlt,
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: p.line)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: fg ?? p.muted),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: t.titleMedium)),
            ]),
            const SizedBox(height: 6),
            Text(text, style: t.bodyMedium),
            ...children,
          ]),
        );

    switch (b.status) {
      case BookingStatus.requested:
      case BookingStatus.pending:
        return panel(Icons.hourglass_top_rounded, 'Waiting for the host',
            'The host is reviewing your request. We\u2019ll notify you when they respond.');
      case BookingStatus.accepted:
        return panel(
          Icons.celebration_outlined,
          'The host accepted!',
          'Pay the booking fee${b.bookingFeeAmount != null ? ' of ${formatRs(b.bookingFeeAmount!)}' : ''} to confirm your booking and unlock the exact address.'
              '${b.paymentDueAt != null ? '\nPay before ${formatDateTime(b.paymentDueAt!)}.' : ''}',
          bg: p.verifiedBg,
          fg: p.verified,
          children: [
            const SizedBox(height: 14),
            AppButton(
                label: 'Pay booking fee', loading: _busy, onPressed: _pay),
          ],
        );
      case BookingStatus.paid:
      case BookingStatus.confirmed:
      case BookingStatus.checkedIn:
        return panel(
          Icons.verified_rounded,
          b.status == BookingStatus.checkedIn
              ? 'You\u2019re checked in'
              : 'You\u2019re all set',
          b.amountDueAtCheckIn != null
              ? 'Pay ${formatRs(b.amountDueAtCheckIn!)} to the host at check-in.'
              : 'Your booking fee is paid.',
          bg: p.verifiedBg,
          fg: p.verified,
          children: [
            if ((b.ownerName ?? '').isNotEmpty ||
                (b.ownerPhone ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: Text(
                        'Host: ${b.ownerName ?? ''}${b.ownerPhone != null ? ' \u00b7 ${b.ownerPhone}' : ''}',
                        style: t.titleSmall)),
                if (b.ownerPhone != null && b.ownerPhone!.isNotEmpty)
                  IconButton.filledTonal(
                    tooltip: 'Call host',
                    icon: const Icon(Icons.call_rounded),
                    onPressed: () =>
                        launchUrl(Uri(scheme: 'tel', path: b.ownerPhone)),
                  ),
              ]),
            ],
          ],
        );
      case BookingStatus.completed:
        return panel(
            Icons.star_rounded, 'Stay completed', 'We hope it went well!',
            bg: p.verifiedBg, fg: p.verified);
      case BookingStatus.rejected:
        return panel(
            Icons.block_rounded,
            'The host declined',
            b.cancellationReason ??
                'This request was not accepted. You can look for another place.',
            fg: p.error);
      case BookingStatus.expired:
        return panel(Icons.timer_off_rounded, 'This request expired',
            'It was not completed in time. You can send a new request.',
            fg: p.error);
      case BookingStatus.cancelled:
      case BookingStatus.noShow:
        return panel(Icons.cancel_rounded, b.status.label,
            b.cancellationReason ?? 'This booking is closed.',
            fg: p.error);
    }
  }

  // ---------------- host ----------------

  Widget _hostStatus(AppPalette p, TextTheme t) {
    final text = switch (b.status) {
      BookingStatus.requested ||
      BookingStatus.pending =>
        'A guest wants to book your place. Accept or decline.',
      BookingStatus.accepted =>
        'Accepted. Waiting for the guest to pay the booking fee${b.paymentDueAt != null ? ' (due ${formatDateTime(b.paymentDueAt!)})' : ''}.',
      BookingStatus.paid ||
      BookingStatus.confirmed =>
        'Booking fee paid. Check the guest in when they arrive.',
      BookingStatus.checkedIn =>
        'Guest is checked in. Mark the stay completed when it ends.',
      BookingStatus.completed => 'This stay is completed.',
      _ => 'This booking is closed (${b.status.label.toLowerCase()}).',
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(color: p.line)),
      child: Text(text, style: t.bodyLarge),
    );
  }

  List<Widget> _actions() {
    if (widget.asHost) {
      switch (b.status) {
        case BookingStatus.requested:
        case BookingStatus.pending:
          return [
            const SizedBox(height: 10),
            AppButton(
                label: 'Accept request',
                loading: _busy,
                onPressed: () => _run(
                    () => ref.read(acceptBookingProvider)(b.id),
                    'Request accepted.')),
            const SizedBox(height: 8),
            AppButton(
                label: 'Decline',
                variant: AppButtonVariant.secondary,
                onPressed: _busy ? null : _reject),
          ];
        case BookingStatus.paid:
        case BookingStatus.confirmed:
          return [
            const SizedBox(height: 10),
            AppButton(
                label: 'Check guest in',
                loading: _busy,
                onPressed: () => _run(
                    () => ref.read(checkInGuestProvider)(b.id),
                    'Guest checked in.')),
            const SizedBox(height: 8),
            AppButton(
                label: 'Mark as no-show',
                variant: AppButtonVariant.secondary,
                onPressed: _busy
                    ? null
                    : () => _run(() => ref.read(markNoShowProvider)(b.id),
                        'Marked as no-show.')),
          ];
        case BookingStatus.checkedIn:
          return [
            const SizedBox(height: 10),
            AppButton(
                label: 'Mark stay completed',
                loading: _busy,
                onPressed: () => _run(
                    () => ref.read(completeBookingProvider)(b.id),
                    'Stay completed.')),
          ];
        default:
          return const [];
      }
    }
    return [
      if (b.canReview) ...[
        const SizedBox(height: 10),
        AppButton(
            label: 'Write a review',
            icon: Icons.star_rounded,
            onPressed: _review),
      ],
      if (b.status.isCancellable) ...[
        const SizedBox(height: 10),
        AppButton(
            label: 'Cancel booking',
            variant: AppButtonVariant.ghost,
            loading: _busy,
            onPressed: _cancel),
        if (b.status == BookingStatus.paid ||
            b.status == BookingStatus.confirmed)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
                'Cancelling after paying the booking fee may affect your refund.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center),
          ),
      ],
    ];
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.title, required this.action});
  final String title;
  final String action;
  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _reason = TextEditingController();
  bool _error = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(
          controller: _reason,
          maxLines: 3,
          decoration: InputDecoration(
              hintText: 'Tell them why',
              errorText: _error ? 'Please give a reason' : null),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back')),
          TextButton(
            onPressed: () {
              final text = _reason.text.trim();
              if (text.isEmpty) {
                setState(() => _error = true);
              } else {
                Navigator.pop(context, text);
              }
            },
            child: Text(widget.action),
          ),
        ],
      );
}

/// The exact address and map unlock once the booking fee is paid.
class _LocationSection extends ConsumerWidget {
  const _LocationSection({required this.booking});
  final BookingDetail booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final b = booking;
    final area =
        b.listingAddress == null ? null : publicArea(b.listingAddress!);

    Widget card(List<Widget> children) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: p.line),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: children),
        );

    if (!b.status.unlocksLocation) {
      final closed = b.status.tone == BookingTone.negative;
      return card([
        Row(children: [
          Icon(Icons.lock_outline_rounded, color: p.muted),
          const SizedBox(width: 10),
          Text('Location', style: t.titleMedium),
        ]),
        const SizedBox(height: 8),
        if (area != null)
          Text(area, style: t.bodyLarge?.copyWith(color: p.ink)),
        const SizedBox(height: 4),
        Text(
          closed
              ? 'The exact address is not shared for closed bookings.'
              : 'The exact address and map unlock once the booking fee is paid.',
          style: t.bodyMedium,
        ),
      ]);
    }

    final listing = ref.watch(listingDetailProvider(b.listingId));
    return listing.when(
      loading: () => card([
        const Center(
            child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator()))
      ]),
      error: (_, __) => card([
        Text('Location', style: t.titleMedium),
        const SizedBox(height: 6),
        Text(b.listingAddress ?? 'Could not load the address.',
            style: t.bodyMedium),
      ]),
      data: (l) {
        if (!l.hasLocation) {
          return card([
            Row(children: [
              Icon(Icons.lock_open_rounded, size: 18, color: p.verified),
              const SizedBox(width: 8),
              Text('Exact address', style: t.titleMedium),
            ]),
            const SizedBox(height: 6),
            Text(l.address, style: t.bodyLarge?.copyWith(color: p.ink)),
          ]);
        }
        final point = LatLng(l.latitude, l.longitude);
        void openMap() => context.push(AppRoutes.map(
            lat: l.latitude,
            lng: l.longitude,
            title: l.title,
            address: l.address));
        Future<void> navigate() async {
          final opened =
              await launchGoogleMapsDirections(l.latitude, l.longitude);
          if (!opened && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not open Google Maps.')),
            );
          }
        }

        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: p.line),
          ),
          clipBehavior: Clip.antiAlias,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 180,
              child: Stack(children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: AppMap(
                        center: point,
                        zoom: 16,
                        interactive: false,
                        markers: [pinMarker(point, p.primary)]),
                  ),
                ),
                Positioned.fill(
                    child: Material(
                        color: Colors.transparent,
                        child: InkWell(onTap: openMap))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.lock_open_rounded,
                          size: 18, color: p.verified),
                      const SizedBox(width: 8),
                      Text('Exact address', style: t.titleMedium),
                    ]),
                    const SizedBox(height: 6),
                    Text(l.address, style: t.bodyLarge?.copyWith(color: p.ink)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: AppButton(
                        label: 'Navigate with Google Maps',
                        icon: Icons.navigation_rounded,
                        onPressed: navigate,
                      ),
                    ),
                  ]),
            ),
          ]),
        );
      },
    );
  }
}
