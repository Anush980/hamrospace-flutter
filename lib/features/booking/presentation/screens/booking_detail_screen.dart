import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/maps_launcher.dart';
import 'package:hamrospace/core/utils/privacy.dart';
import 'package:hamrospace/core/widgets/app_map.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/presentation/utils/booking_actions.dart';
import 'package:hamrospace/features/booking/presentation/widgets/pay_booking_sheet.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/review/presentation/widgets/review_sheet.dart';
import 'package:latlong2/latlong.dart';

/// Booking detail for both roles. ONE primary action per state; destructive actions live in the overflow menu.
class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({super.key, required this.id, this.asHost = false});
  final String id;
  final bool asHost;

  @override
  ConsumerState<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  bool _busy = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      final current = ref.read(bookingDetailProvider(widget.id)).valueOrNull;
      if (current != null && current.status.isActive && !_busy) {
        ref.invalidate(bookingDetailProvider(widget.id));
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    ref.invalidate(bookingDetailProvider(widget.id));
    try {
      await ref.read(bookingDetailProvider(widget.id).future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(bookingsRefreshTickProvider, (prev, next) {
      if (prev != next && mounted) _reload();
    });
    final async = ref.watch(bookingDetailProvider(widget.id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking details'),
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          failure: e is Failure ? e : const Failure(type: FailureType.unknown, message: 'Could not load this booking.'),
          onRetry: _reload,
        ),
        data: (booking) => _Body(
          booking: booking,
          asHost: widget.asHost,
          busy: _busy,
          onBusy: (v) => setState(() => _busy = v),
          onReload: _reload,
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.booking, required this.asHost, required this.busy, required this.onBusy, required this.onReload});
  final BookingDetail booking;
  final bool asHost;
  final bool busy;
  final ValueChanged<bool> onBusy;
  final Future<void> Function() onReload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = _BookingVm.from(booking: booking, asHost: asHost);

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: onReload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _HeaderCard(booking: booking, vm: vm),
                const SizedBox(height: 12),
                _StatusCard(booking: booking, vm: vm, asHost: asHost),
                if ((booking.notes ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _MessageCard(booking: booking, asHost: asHost),
                ],
                if (vm.showQuickActions) ...[
                  const SizedBox(height: 12),
                  _QuickActions(booking: booking, asHost: asHost),
                ],
                if (booking.status.unlocksLocation)
                  _ContactCard(booking: booking, asHost: asHost),
                const SizedBox(height: 12),
                _PriceBreakdown(booking: booking),
                if (booking.guestRefundStatus != SettlementStatus.none ||
                    booking.hostPayoutStatus != SettlementStatus.none) ...[
                  const SizedBox(height: 12),
                  _SettlementCard(booking: booking, asHost: asHost),
                ],
                const SizedBox(height: 12),
                _DetailsCard(booking: booking, asHost: asHost),
                const SizedBox(height: 12),
                _LocationSection(booking: booking, asHost: asHost),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        if (vm.hasBottomBar)
          _BottomBar(
            booking: booking,
            asHost: asHost,
            vm: vm,
            busy: busy,
            onBusy: onBusy,
            onReload: onReload,
          ),
      ],
    );
  }
}

class _BookingVm {
  const _BookingVm({
    required this.statusLabel,
    required this.statusLine,
    required this.tone,
    required this.step2Done,
    required this.step3Done,
    required this.step2Label,
    required this.primaryAction,
    required this.secondaryAction,
    required this.showQuickActions,
    required this.showMenuCancel,
  });

  final String statusLabel;
  final String statusLine;
  final BookingTone tone;
  final bool step2Done;
  final bool step3Done;
  final String step2Label;
  final _ActionKind? primaryAction;
  final _ActionKind? secondaryAction;
  final bool showQuickActions;
  final bool showMenuCancel;

  bool get hasBottomBar => primaryAction != null || secondaryAction != null;
  bool get showProgress => true;

  static _BookingVm from({required BookingDetail booking, required bool asHost}) {
    final s = booking.status;
    final declined = s == BookingStatus.rejected || s == BookingStatus.expired || s == BookingStatus.cancelled || s == BookingStatus.noShow;
    final step2Done = !declined && s != BookingStatus.requested && s != BookingStatus.pending;

    String step2Label = 'Host accepts';
    if (s == BookingStatus.rejected) step2Label = 'Declined';
    if (s == BookingStatus.expired) step2Label = 'Expired';
    if (s == BookingStatus.cancelled) step2Label = 'Cancelled';

    final isMoveInDay = _isMoveInDay(booking.moveInDate);
    final days = _daysUntilMoveIn(booking.moveInDate);

    if (!asHost) {
      // GUEST
      switch (s) {
        case BookingStatus.requested:
        case BookingStatus.pending:
          final hasCounter = booking.counterPrice != null;
          return _BookingVm(
            statusLabel: hasCounter ? 'Host sent a counter-offer' : 'Waiting for host',
            statusLine: hasCounter
                ? 'The host sent a counter-offer. Accept to confirm or cancel.'
                : (booking.offeredPrice != null
                    ? 'Your request with an offer was sent. The host needs to accept before it is confirmed.'
                    : 'Your request was sent. The host needs to accept before it is confirmed.'),
            tone: hasCounter ? BookingTone.positive : BookingTone.neutral,
            step2Done: false,
            step3Done: false,
            step2Label: step2Label,
            primaryAction: hasCounter ? _ActionKind.acceptCounter : null,
            secondaryAction: _ActionKind.cancelRequest,
            showQuickActions: false,
            showMenuCancel: false,
          );
        case BookingStatus.accepted:
          return _BookingVm(
            statusLabel: 'Agreed. Confirm your booking',
            statusLine: 'The details are agreed. Tap Pay below to choose a payment method and confirm.',
            tone: BookingTone.positive,
            step2Done: true,
            step3Done: false,
            step2Label: step2Label,
            primaryAction: _ActionKind.pay,
            secondaryAction: _ActionKind.cancelRequest,
            showQuickActions: false,
            showMenuCancel: true,
          );
        case BookingStatus.paid:
        case BookingStatus.confirmed:
          return _BookingVm(
            statusLabel: isMoveInDay ? 'Call host to confirm · Move-in today' : 'Confirmed · Call host to confirm',
            statusLine: 'Host contact details are unlocked. Call the host to confirm${booking.listingNegotiable ? ' or negotiate the price.' : '.'}',
            tone: BookingTone.positive,
            step2Done: true,
            step3Done: true,
            step2Label: step2Label,
            primaryAction: _ActionKind.navigate,
            secondaryAction: _ActionKind.cancelRequest,
            showQuickActions: true,
            showMenuCancel: false,
          );
        case BookingStatus.checkedIn:
          return _BookingVm(
            statusLabel: 'Checked in',
            statusLine: booking.checkedInAt != null
                ? 'Enjoy your stay! Checked in on ${formatDateTime(booking.checkedInAt!)}.'
                : 'Enjoy your stay! You are checked in.',
            tone: BookingTone.positive,
            step2Done: true,
            step3Done: true,
            step2Label: step2Label,
            primaryAction: booking.canReview ? _ActionKind.leaveReview : _ActionKind.checkOut,
            secondaryAction: booking.canReview ? _ActionKind.checkOut : null,
            showQuickActions: true,
                        showMenuCancel: false,
          );
        case BookingStatus.completed:
          return _BookingVm(
            statusLabel: 'Checked out',
            statusLine: 'You have checked out. Stay kept for your records.',
            tone: BookingTone.positive,
            step2Done: true,
            step3Done: true,
            step2Label: step2Label,
            primaryAction: booking.canReview ? _ActionKind.leaveReview : _ActionKind.findAnother,
            secondaryAction: null,
            showQuickActions: false,
                        showMenuCancel: false,
          );
        case BookingStatus.rejected:
        case BookingStatus.cancelled:
        case BookingStatus.expired:
        case BookingStatus.noShow:
          return _BookingVm(
            statusLabel: s.label,
            statusLine: _closedLine(s, booking.cancellationReason),
            tone: BookingTone.negative,
            step2Done: step2Done,
            step3Done: false,
            step2Label: step2Label,
            primaryAction: _ActionKind.findAnother,
            secondaryAction: null,
            showQuickActions: false,
                        showMenuCancel: false,
          );
      }
    }

    // HOST
    switch (s) {
      case BookingStatus.requested:
      case BookingStatus.pending:
        return _BookingVm(
          statusLabel: 'New request',
          statusLine: 'Review the request, then accept, send your best price, or decline.',
          tone: BookingTone.neutral,
          step2Done: false,
          step3Done: false,
          step2Label: step2Label,
          primaryAction: _ActionKind.accept,
          secondaryAction: _ActionKind.decline,
          showQuickActions: false,
                    showMenuCancel: false,
        );
      case BookingStatus.accepted:
        return _BookingVm(
          statusLabel: 'Waiting for guest to confirm',
          statusLine: 'The details are agreed. Waiting for the guest to choose a payment method and confirm the booking.',
          tone: BookingTone.neutral,
          step2Done: true,
          step3Done: false,
          step2Label: step2Label,
          primaryAction: null,
          secondaryAction: _ActionKind.decline,
          showQuickActions: false,
                    showMenuCancel: true,
        );
      case BookingStatus.paid:
      case BookingStatus.confirmed:
        final isCash = booking.bookingFeeStatus == BookingFeeStatus.notRequired;
        final prefix = isCash ? 'Confirmed' : 'Paid';
        return _BookingVm(
          statusLabel: isMoveInDay
              ? '$prefix. Guest arriving today'
              : '$prefix${days != null ? '. Move-in in $days day${days == 1 ? '' : 's'}' : ''}',
          statusLine: isMoveInDay
              ? 'Guest is arriving today. Confirm check-in when they arrive.'
              : (isCash
                  ? 'Booking confirmed. Contact details are unlocked.'
                  : 'Booking fee paid. Contact details are unlocked.'),
          tone: BookingTone.positive,
          step2Done: true,
          step3Done: true,
          step2Label: step2Label,
          primaryAction: _ActionKind.checkIn,
          secondaryAction: _ActionKind.cancelRequest,
          showQuickActions: true,
          showMenuCancel: booking.status.isCancellable,
        );
      case BookingStatus.checkedIn:
        return _BookingVm(
          statusLabel: 'Checked in',
          statusLine: booking.checkedInAt != null
              ? 'Guest checked in on ${formatDateTime(booking.checkedInAt!)}.'
              : 'Guest has checked in.',
          tone: BookingTone.positive,
          step2Done: true,
          step3Done: true,
          step2Label: step2Label,
          primaryAction: _ActionKind.checkOut,
          secondaryAction: null,
          showQuickActions: true,
                    showMenuCancel: false,
        );
      case BookingStatus.completed:
        return _BookingVm(
          statusLabel: 'Checked out',
          statusLine: 'Guest has checked out. Booking kept for your records.',
          tone: BookingTone.positive,
          step2Done: true,
          step3Done: true,
          step2Label: step2Label,
          primaryAction: null,
          secondaryAction: null,
          showQuickActions: false,
                    showMenuCancel: false,
        );
      case BookingStatus.rejected:
      case BookingStatus.cancelled:
      case BookingStatus.expired:
      case BookingStatus.noShow:
        return _BookingVm(
          statusLabel: s.label,
          statusLine: _closedLine(s, booking.cancellationReason),
          tone: BookingTone.negative,
          step2Done: step2Done,
          step3Done: false,
          step2Label: step2Label,
          primaryAction: null,
          secondaryAction: null,
          showQuickActions: false,
                    showMenuCancel: false,
        );
    }
  }

  static String _closedLine(BookingStatus s, String? reason) {
    final base = switch (s) {
      BookingStatus.rejected => 'This request was declined.',
      BookingStatus.cancelled => 'This booking was cancelled.',
      BookingStatus.expired => 'This request expired.',
      BookingStatus.noShow => 'Guest was marked as no-show.',
      _ => 'This booking is closed.',
    };
    final r = (reason ?? '').trim();
    return r.isEmpty ? base : '$base Reason: $r';
  }
}

enum _ActionKind { cancelRequest, pay, messageHost, callHost, navigate, findAnother, accept, decline, counterOffer, acceptCounter, messageGuest, callGuest, checkIn, checkOut, markNoShow, leaveReview }

bool _isMoveInDay(DateTime? d) {
  if (d == null) return false;
  final now = DateTime.now();
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(d.year, d.month, d.day);
  return a == b;
}

bool _moveInPassed(DateTime? d) {
  if (d == null) return false;
  final now = DateTime.now();
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(d.year, d.month, d.day);
  return b.isBefore(a);
}

int? _daysUntilMoveIn(DateTime? d) {
  if (d == null) return null;
  final now = DateTime.now();
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(d.year, d.month, d.day);
  final diff = b.difference(a).inDays;
  return diff < 0 ? null : diff;
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.booking, required this.vm});
  final BookingDetail booking;
  final _BookingVm vm;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final area = booking.listingAddress == null ? null : publicArea(booking.listingAddress!);
    final statusColor = switch (vm.tone) {
      BookingTone.positive => p.verified,
      BookingTone.negative => p.error,
      BookingTone.neutral => p.muted,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(AppRadii.card), border: Border.all(color: p.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(booking.listingTitle, style: t.titleLarge),
        if (area != null) ...[
          const SizedBox(height: 4),
          Text(area, style: t.bodyMedium?.copyWith(color: p.muted)),
        ],
        const SizedBox(height: 10),
        Row(children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(child: Text(vm.statusLabel, style: t.titleSmall?.copyWith(color: statusColor, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.push(AppRoutes.listing(booking.listingId)),
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 40), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            icon: const Icon(Icons.home_outlined, size: 18),
            label: const Text('View listing'),
          ),
        ),
      ]),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.booking, required this.vm, required this.asHost});
  final BookingDetail booking;
  final _BookingVm vm;
  final bool asHost;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final showProgress = booking.status != BookingStatus.checkedIn && booking.status != BookingStatus.completed;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(AppRadii.card), border: Border.all(color: p.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (showProgress) ...[
          _Progress(booking: booking, vm: vm),
          const SizedBox(height: 12),
        ],
        Text(vm.statusLine, style: t.bodyMedium?.copyWith(color: p.body)),
        if (!asHost && booking.status == BookingStatus.accepted) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(10), border: Border.all(color: p.line)),
            child: Row(children: [
              Icon(Icons.schedule_rounded, size: 16, color: p.ink),
              const SizedBox(width: 8),
              Expanded(child: Text('Choose a payment method below and confirm your booking.', style: t.bodySmall?.copyWith(color: p.ink, fontWeight: FontWeight.w600))),
            ]),
          ),
        ],
        if (!asHost && booking.bookingFeeStatus == BookingFeeStatus.notRequired && booking.status == BookingStatus.confirmed) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(10), border: Border.all(color: p.line)),
            child: Row(children: [
              Icon(Icons.call_rounded, size: 16, color: p.ink),
              const SizedBox(width: 8),
              Expanded(child: Text('Contact unlocked. Call the owner to confirm availability, then pay cash on door.', style: t.bodySmall?.copyWith(color: p.ink, fontWeight: FontWeight.w600))),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.booking, required this.asHost});
  final BookingDetail booking;
  final bool asHost;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final notes = (booking.notes ?? '').trim();
    if (notes.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(AppRadii.card), border: Border.all(color: p.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.chat_bubble_outline_rounded, size: 18, color: p.muted),
          const SizedBox(width: 8),
          Text(asHost ? 'Message from guest' : 'Your message to host', style: t.titleMedium),
        ]),
        const SizedBox(height: 8),
        Text(notes, style: t.bodyMedium?.copyWith(color: p.body)),
      ]),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.booking, required this.vm});
  final BookingDetail booking;
  final _BookingVm vm;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    const s1 = true;
    final s2 = vm.step2Done;
    final s3 = vm.step3Done;
    final declined = booking.status == BookingStatus.rejected || booking.status == BookingStatus.cancelled || booking.status == BookingStatus.expired || booking.status == BookingStatus.noShow;
    final step3Label = booking.bookingFeeStatus == BookingFeeStatus.notRequired ? 'Confirmed' : 'Fee paid';

    Widget dot(bool done, bool bad) => Container(width: 10, height: 10, decoration: BoxDecoration(color: bad ? p.error : (done ? p.verified : p.line), shape: BoxShape.circle));
    Widget line(bool done) => Expanded(child: Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 6), decoration: BoxDecoration(color: done ? p.verified : p.line, borderRadius: BorderRadius.circular(2))));

    return Column(children: [
      Row(children: [dot(s1, false), line(s2), dot(s2, declined && !s2), line(s3), dot(s3, false)]),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: Text('Request sent', style: t.bodySmall?.copyWith(fontSize: 11, color: p.muted))),
        Expanded(child: Text(vm.step2Label, textAlign: TextAlign.center, style: t.bodySmall?.copyWith(fontSize: 11, color: p.muted))),
        Expanded(child: Text(step3Label, textAlign: TextAlign.right, style: t.bodySmall?.copyWith(fontSize: 11, color: p.muted))),
      ]),
    ]);
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.booking, required this.asHost});
  final BookingDetail booking;
  final bool asHost;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;

    final name = (asHost ? booking.guestName : booking.ownerName)?.trim() ?? '';
    final phone = (asHost ? booking.guestPhone : booking.ownerPhone)?.trim() ?? '';
    final rawWhatsapp = (asHost ? booking.guestWhatsapp : booking.ownerWhatsapp)?.trim() ?? '';
    final whatsapp = rawWhatsapp.isNotEmpty ? rawWhatsapp : phone;
    final email = (asHost ? booking.guestEmail : null)?.trim() ?? '';

    if (name.isEmpty && phone.isEmpty && whatsapp.isEmpty && email.isEmpty) {
      return const SizedBox.shrink();
    }

    Widget contactRow({
      required IconData icon,
      required String label,
      required String value,
      IconData? actionIcon,
      String? actionTooltip,
      VoidCallback? onAction,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 18, color: p.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: t.bodySmall?.copyWith(color: p.muted)),
                  const SizedBox(height: 2),
                  SelectableText(value, style: t.bodyMedium?.copyWith(color: p.ink, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            if (actionIcon != null && onAction != null)
              IconButton.filledTonal(
                tooltip: actionTooltip,
                onPressed: onAction,
                icon: Icon(actionIcon, size: 18),
              ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_open_rounded, size: 18, color: p.verified),
                const SizedBox(width: 8),
                Text(asHost ? 'Guest contact' : 'Host contact', style: t.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            if (name.isNotEmpty)
              contactRow(
                icon: Icons.person_outline_rounded,
                label: asHost ? 'Guest name' : 'Host name',
                value: name,
              ),
            if (phone.isNotEmpty)
              contactRow(
                icon: Icons.call_outlined,
                label: 'Phone',
                value: phone,
                actionIcon: Icons.call_rounded,
                actionTooltip: asHost ? 'Call guest' : 'Call host',
                onAction: () => launchContactUri(
                  context,
                  Uri(scheme: 'tel', path: phone),
                  'Could not open phone dialer.',
                ),
              ),
            if (whatsapp.isNotEmpty)
              contactRow(
                icon: Icons.chat_outlined,
                label: 'WhatsApp',
                value: whatsapp,
                actionIcon: Icons.chat_rounded,
                actionTooltip: 'Message on WhatsApp',
                onAction: () => launchContactUri(
                  context,
                  whatsappUri(whatsapp),
                  'Could not open WhatsApp.',
                ),
              ),
            if (email.isNotEmpty)
              contactRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: email,
                actionIcon: Icons.mail_outline_rounded,
                actionTooltip: 'Email guest',
                onAction: () => launchContactUri(
                  context,
                  Uri(scheme: 'mailto', path: email),
                  'Could not open email app.',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _navigateToBooking(BuildContext context, WidgetRef ref, BookingDetail booking) =>
    navigateToBookingLocation(
      context,
      ref,
      bookingId: booking.id,
      listingId: booking.listingId,
      latitude: booking.listingLatitude,
      longitude: booking.listingLongitude,
    );

class _QuickActions extends ConsumerWidget {
  const _QuickActions({required this.booking, required this.asHost});
  final BookingDetail booking;
  final bool asHost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final unlocked = booking.status.unlocksLocation;

    final actions = <Widget>[];

    if (!asHost && unlocked && (booking.ownerPhone ?? '').trim().isNotEmpty) {
      final phone = booking.ownerPhone!.trim();
      actions.add(_QuickActionButton(
        icon: Icons.call_rounded,
        label: 'Call host',
        onTap: () => launchContactUri(context, Uri(scheme: 'tel', path: phone), 'Could not open phone dialer.'),
      ));
    }

    final hostWhatsapp = (booking.ownerWhatsapp?.trim().isNotEmpty == true)
        ? booking.ownerWhatsapp!.trim()
        : (booking.ownerPhone ?? '').trim();
    if (!asHost && unlocked && hostWhatsapp.isNotEmpty) {
      actions.add(_QuickActionButton(
        icon: Icons.chat_rounded,
        label: 'WhatsApp',
        onTap: () => launchContactUri(context, whatsappUri(hostWhatsapp), 'Could not open WhatsApp.'),
      ));
    }

    if (asHost && unlocked && (booking.guestPhone ?? '').trim().isNotEmpty) {
      final phone = booking.guestPhone!.trim();
      actions.add(_QuickActionButton(
        icon: Icons.call_rounded,
        label: 'Call guest',
        onTap: () => launchContactUri(context, Uri(scheme: 'tel', path: phone), 'Could not open phone dialer.'),
      ));
    }

    final guestWhatsapp = (booking.guestWhatsapp?.trim().isNotEmpty == true)
        ? booking.guestWhatsapp!.trim()
        : (booking.guestPhone ?? '').trim();
    if (asHost && unlocked && guestWhatsapp.isNotEmpty) {
      actions.add(_QuickActionButton(
        icon: Icons.chat_rounded,
        label: 'WhatsApp',
        onTap: () => launchContactUri(context, whatsappUri(guestWhatsapp), 'Could not open WhatsApp.'),
      ));
    }

    if (asHost && unlocked && (booking.guestEmail ?? '').trim().isNotEmpty) {
      final email = booking.guestEmail!.trim();
      actions.add(_QuickActionButton(
        icon: Icons.email_outlined,
        label: 'Email guest',
        onTap: () => launchContactUri(context, Uri(scheme: 'mailto', path: email), 'Could not open email app.'),
      ));
    }

    // Same behaviour as tapping the map in the location card below.
    if (unlocked) {
      actions.add(_QuickActionButton(
        icon: Icons.map_outlined,
        label: 'Map',
        onTap: () => viewBookingLocation(
          context,
          ref,
          bookingId: booking.id,
          listingId: booking.listingId,
          latitude: booking.listingLatitude,
          longitude: booking.listingLongitude,
        ),
      ));
    }

    // Navigate (when unlocked) - guest mainly; host has map card action.
    if (unlocked && !asHost) {
      actions.add(_QuickActionButton(
        icon: Icons.navigation_rounded,
        label: 'Navigate',
        onTap: () => _navigateToBooking(context, ref, booking),
      ));
    }

    if (actions.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(AppRadii.card), border: Border.all(color: p.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Quick actions', style: t.titleSmall),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 8, children: actions),
      ]),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minWidth: 72, minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20, color: p.ink),
            const SizedBox(height: 4),
            Text(label, style: t.bodySmall?.copyWith(color: p.body, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.booking, required this.asHost});
  final BookingDetail booking;
  final bool asHost;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final b = booking;

    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 120, child: Text(label, style: t.bodySmall?.copyWith(color: p.muted))),
            Expanded(child: Text(value, style: t.bodyMedium?.copyWith(color: p.ink))),
          ]),
        );

    final people = b.numberOfGuests != null ? '${b.numberOfGuests} guest${b.numberOfGuests == 1 ? '' : 's'}' : null;
    final stay = b.numberOfNights != null ? '${b.numberOfNights} night${b.numberOfNights == 1 ? '' : 's'}' : null;
    final cancellationReason = (b.cancellationReason ?? '').trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(AppRadii.card), border: Border.all(color: p.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Details', style: t.titleMedium),
        const SizedBox(height: 8),
        if (asHost) row('Guest', b.guestName ?? 'Guest'),
        row('Move-in', b.moveInDate != null ? formatDate(b.moveInDate!) : 'Not set'),

        if (stay != null) row('Duration', stay),
        if (people != null) row('Guests', people),
        row('Requested', b.createdAt != null ? formatDateTime(b.createdAt!) : '—'),
        if (b.paymentMethod != null) row('Payment', b.paymentMethod!.label),
        if (b.bookingFeePaidAt != null) row('Fee paid', formatDateTime(b.bookingFeePaidAt!)),
        if (b.checkedInAt != null) row('Checked in', formatDateTime(b.checkedInAt!)),
        if (cancellationReason.isNotEmpty) row('Reason', cancellationReason),
      ]),
    );
  }
}

class _PriceBreakdown extends ConsumerWidget {
  const _PriceBreakdown({required this.booking});
  final BookingDetail booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final b = booking;

    final platformFee = b.platformFeeAmount ?? 0;
    final rent = b.monthlyRent;
    final offered = b.offeredPrice;
    final counter = b.counterPrice;
    final agreed = switch (b.status) {
      BookingStatus.accepted ||
      BookingStatus.paid ||
      BookingStatus.confirmed ||
      BookingStatus.checkedIn ||
      BookingStatus.completed =>
        b.counterPrice ?? b.offeredPrice ?? b.monthlyRent,
      _ => null,
    };
    final deposit = b.securityDepositAmount;
    final hasDeposit = deposit != null && deposit > 0;
    // Move-in due is only the security deposit + platform fee; rent is paid later.
    final dueAtMoveIn = (deposit ?? 0) + platformFee;

    String money(num? v) => v == null ? '—' : formatRs(v);

    Widget row(String label, String value, {bool bold = false, Color? valueColor}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(child: Text(label, style: t.bodyMedium?.copyWith(color: p.body, fontWeight: bold ? FontWeight.w700 : FontWeight.w500))),
            Text(value, style: t.bodyMedium?.copyWith(color: valueColor ?? p.ink, fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          ]),
        );

    final showRefundRule = b.bookingFeeStatus == BookingFeeStatus.refundPending ||
        b.bookingFeeStatus == BookingFeeStatus.refunded ||
        b.bookingFeeStatus == BookingFeeStatus.forfeited ||
        b.status == BookingStatus.cancelled ||
        b.status == BookingStatus.rejected ||
        b.status == BookingStatus.expired;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(AppRadii.card), border: Border.all(color: p.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Price breakdown', style: t.titleMedium),
        const SizedBox(height: 6),
        if (agreed == null) ...[
          if (rent != null)
            row('Rent${b.pricingType != null ? ' (${b.pricingType!.unit})' : ''}', money(rent)),
          if (offered != null) row('Offered rent', money(offered)),
          if (counter != null) row('Counter offer', money(counter)),
        ],
        if (agreed != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.line),
            ),
            child: Row(children: [
              Icon(Icons.handshake_outlined, size: 16, color: p.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Agreed rent',
                  style: t.bodyMedium?.copyWith(color: p.ink, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                money(agreed),
                style: t.bodyMedium?.copyWith(color: p.ink, fontWeight: FontWeight.w800),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 10),
        // Deposit + platform fee only. Rent is shown above so it never reads as
        // part of what is due at move-in.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: p.surfaceAlt,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasDeposit) row('Security deposit', money(deposit)),
              row('Platform fee', money(platformFee)),
              Divider(height: 1, color: p.line),
              const SizedBox(height: 6),
              row('Estimated due at move-in', money(dueAtMoveIn), bold: true, valueColor: p.ink),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 4),
                child: Text(
                  'Rent is paid to the host after move-in.',
                  style: t.bodySmall?.copyWith(color: p.muted),
                ),
              ),
            ],
          ),
        ),
        if (showRefundRule) ...[
          const SizedBox(height: 10),
          Text(
            'Platform fee is non-refundable. Refunds take 2-3 business days where applicable.',
            style: t.bodySmall?.copyWith(color: p.muted),
          ),
        ],
      ]),
    );
  }
}

const _destructiveRed = Color(0xFFD92D20);

class _PaymentSection extends ConsumerStatefulWidget {
  const _PaymentSection({required this.booking, required this.onBusy, required this.onReload});
  final BookingDetail booking;
  final ValueChanged<bool> onBusy;
  final Future<void> Function() onReload;

  @override
  ConsumerState<_PaymentSection> createState() => _PaymentSectionState();
}

class _PaymentSectionState extends ConsumerState<_PaymentSection> {
  PaymentMethod _method = PaymentMethod.cash;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.booking.paymentMethod == PaymentMethod.khalti && AppConfig.khaltiEnabled) {
      _method = PaymentMethod.khalti;
    }
  }

  Future<void> _confirmBooking(num dueAtMoveIn) async {
    if (_method == PaymentMethod.khalti) {
      final paid = await PayBookingSheet.show(context, widget.booking);
      if (!mounted || paid != true) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment successful. Your booking is confirmed.')),
      );
      await widget.onReload();
      return;
    }

    final ok = await _confirm(
      context,
      title: 'Confirm this booking?',
      message: dueAtMoveIn > 0
          ? 'You chose cash on door. Confirm the booking now and pay ${formatRs(dueAtMoveIn)} to the host when you move in.'
          : 'You chose cash on door. Confirm the booking now and pay the host directly when you move in.',
      confirmLabel: 'Confirm booking',
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    widget.onBusy(true);
    final res = await ref.read(confirmBookingProvider)(widget.booking.id);
    if (!mounted) return;
    setState(() => _busy = false);
    widget.onBusy(false);
    res.fold(
      (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message))),
      (_) async {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking confirmed. Pay cash when you arrive.')),
        );
        await widget.onReload();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final b = widget.booking;

    final deposit = b.securityDepositAmount;
    final bookingFee = b.bookingFeeAmount ?? 0;
    final platformFee = b.platformFeeAmount ??
        ((bookingFee > 0 && b.ownerCreditAmount != null) ? (bookingFee - b.ownerCreditAmount!) : 0);
    final agreed = b.counterPrice ?? b.offeredPrice ?? b.monthlyRent;
    final dueAtMoveIn = (deposit ?? 0) + platformFee;
    const khaltiEnabled = AppConfig.khaltiEnabled;

    String money(num? v) => v == null ? '—' : formatRs(v);

    Widget row(String label, String value, {bool bold = false, Color? valueColor}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(child: Text(label, style: t.bodyMedium?.copyWith(color: p.body, fontWeight: bold ? FontWeight.w700 : FontWeight.w500))),
            Text(value, style: t.bodyMedium?.copyWith(color: valueColor ?? p.ink, fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          ]),
        );

    final stay = b.numberOfNights != null ? '${b.numberOfNights} night${b.numberOfNights == 1 ? '' : 's'}' : null;
    final people = b.numberOfGuests != null ? '${b.numberOfGuests} guest${b.numberOfGuests == 1 ? '' : 's'}' : null;
    final duration = [stay, people].whereType<String>().join(' · ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.verified_outlined, size: 20, color: p.verified),
          const SizedBox(width: 8),
          Expanded(child: Text('Confirm your booking', style: t.titleMedium)),
        ]),
        const SizedBox(height: 6),
        Text(
          'You and the host agreed on the details. Review the confirmed booking, choose a payment method, then confirm.',
          style: t.bodyMedium?.copyWith(color: p.body),
        ),
        if (b.paymentDueAt != null) ...[
          const SizedBox(height: 6),
          Text('Confirm before ${formatDateTime(b.paymentDueAt!)}', style: t.bodySmall?.copyWith(color: p.error, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.line)),
          child: Column(children: [
            row('Move-in', b.moveInDate != null ? formatDate(b.moveInDate!) : 'Not set'),
            if (duration.isNotEmpty) row('Stay', duration),
            row('Agreed rent', money(agreed), bold: true),
            if (deposit != null && deposit > 0) row('Security deposit', money(deposit)),
            row('Platform fee', money(platformFee)),
            if (bookingFee > 0) row('Booking fee', money(bookingFee)),
            Divider(height: 1, color: p.line),
            const SizedBox(height: 6),
            row('Due at move-in', money(dueAtMoveIn), bold: true, valueColor: p.ink),
          ]),
        ),
        const SizedBox(height: 16),
        Text('Payment method', style: t.titleSmall),
        const SizedBox(height: 8),
        _PaymentOptionTile(
          selected: _method == PaymentMethod.cash,
          enabled: true,
          onTap: () => setState(() => _method = PaymentMethod.cash),
          leading: Icon(Icons.payments_outlined, size: 22, color: p.ink),
          title: 'Cash on door',
          subtitle: 'Pay the host directly when you move in',
        ),
        const SizedBox(height: 8),
        _PaymentOptionTile(
          selected: _method == PaymentMethod.khalti,
          enabled: khaltiEnabled,
          onTap: () => setState(() => _method = PaymentMethod.khalti),
          leading: Opacity(
            opacity: khaltiEnabled ? 1 : 0.45,
            child: Image.asset('assets/khalti/khalti-logo.png', width: 24, height: 24, fit: BoxFit.cover),
          ),
          title: 'Khalti',
          subtitle: khaltiEnabled ? 'Pay now with your Khalti wallet' : 'Unavailable right now',
          badge: khaltiEnabled ? null : 'Coming soon',
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _busy ? null : () => _confirmBooking(dueAtMoveIn),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: _busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : const Text('Confirm Booking'),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Your exact address and host contact unlock as soon as the booking is confirmed.',
          style: t.bodySmall?.copyWith(color: p.muted),
        ),
      ]),
    );
  }
}

class _PaymentOptionTile extends StatelessWidget {
  const _PaymentOptionTile({
    required this.selected,
    required this.enabled,
    required this.onTap,
    required this.leading,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final Widget leading;
  final String title;
  final String subtitle;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final borderColor = selected ? p.accent : p.line;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: title,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? p.primarySoft : p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: selected ? 1.6 : 1),
          ),
          child: Row(children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  title,
                  style: t.titleSmall?.copyWith(
                    color: enabled ? p.ink : p.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: t.bodySmall?.copyWith(color: p.muted)),
              ]),
            ),
            if (badge != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.line)),
                child: Text(badge!, style: t.bodySmall?.copyWith(color: p.muted, fontWeight: FontWeight.w600, fontSize: 11)),
              ),
              const SizedBox(width: 8),
            ],
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
              size: 22,
              color: !enabled ? p.muted.withValues(alpha: 0.5) : (selected ? p.accent : p.muted),
            ),
          ]),
        ),
      ),
    );
  }
}

class _BottomBar extends ConsumerWidget {
  const _BottomBar({required this.booking, required this.asHost, required this.vm, required this.busy, required this.onBusy, required this.onReload});
  final BookingDetail booking;
  final bool asHost;
  final _BookingVm vm;
  final bool busy;
  final ValueChanged<bool> onBusy;
  final Future<void> Function() onReload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final primary = vm.primaryAction;
    final secondary = vm.secondaryAction;
    if (primary == null && secondary == null) return const SizedBox.shrink();

    Future<void> run(_ActionKind kind) => _handleAction(context, ref, kind);

    Widget buildPrimary(_ActionKind kind) {
      final label = _primaryLabel(kind, booking);
      final icon = _actionIcon(kind);
      final isNavigate = kind == _ActionKind.navigate;
      return Expanded(
        child: FilledButton.icon(
          onPressed: busy ? null : () => run(kind),
          icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(icon),
          label: Text(label),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            backgroundColor: isNavigate ? p.ink : null,
            foregroundColor: isNavigate ? p.surface : null,
          ),
        ),
      );
    }

    Widget buildSecondary(_ActionKind kind) {
      final isDestructive = kind == _ActionKind.decline || kind == _ActionKind.cancelRequest;
      final style = TextButton.styleFrom(
        minimumSize: const Size(0, 48),
        foregroundColor: isDestructive ? p.muted : p.ink,
        padding: const EdgeInsets.symmetric(horizontal: 14),
      );
      if (kind == _ActionKind.markNoShow) {
        final moveInPassed = _moveInPassed(booking.moveInDate);
        return Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextButton(
              onPressed: (busy || !moveInPassed) ? null : () => run(kind),
              style: style,
              child: const Text("Guest didn't arrive"),
            ),
            if (!moveInPassed)
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 2),
                child: Text('Available after move-in time has passed.', style: t.bodySmall?.copyWith(color: p.muted, fontSize: 11)),
              ),
          ]),
        );
      }
      final label = (kind == _ActionKind.decline && !(booking.status == BookingStatus.requested || booking.status == BookingStatus.pending))
          ? 'Reject booking'
          : _secondaryLabel(kind);
      if (isDestructive && kind != _ActionKind.cancelRequest) {
        return FilledButton(
          onPressed: busy ? null : () => run(kind),
          style: FilledButton.styleFrom(
            backgroundColor: _destructiveRed,
            foregroundColor: Colors.white,
            disabledBackgroundColor: _destructiveRed.withValues(alpha: 0.45),
            disabledForegroundColor: Colors.white,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          child: Text(label),
        );
      }
      return TextButton(onPressed: busy ? null : () => run(kind), style: style, child: Text(label));
    }

    final children = <Widget>[];
    if (primary != null && secondary != null) {
      children.add(buildSecondary(secondary));
      children.add(const SizedBox(width: 12));
      children.add(buildPrimary(primary));
    } else if (primary != null) {
      children.add(buildPrimary(primary));
    } else if (secondary != null) {
      final label = (secondary == _ActionKind.decline && !(booking.status == BookingStatus.requested || booking.status == BookingStatus.pending))
          ? 'Reject booking'
          : _secondaryLabel(secondary);
      final isDestructive = secondary == _ActionKind.decline;
      children.add(Expanded(
        child: isDestructive
            ? FilledButton(
                onPressed: busy ? null : () => run(secondary),
                style: FilledButton.styleFrom(
                  backgroundColor: _destructiveRed,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _destructiveRed.withValues(alpha: 0.45),
                  disabledForegroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                child: Text(label),
              )
            : secondary == _ActionKind.cancelRequest
                ? TextButton(
                    onPressed: busy ? null : () => run(secondary),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: p.ink,
                    ),
                    child: Text(label),
                  )
                : OutlinedButton(
                onPressed: busy ? null : () => run(secondary),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: p.ink,
                ),
                child: Text(label),
              ),
      ));
    }

    final showNoShowRow = asHost &&
        (booking.status == BookingStatus.paid ||
            booking.status == BookingStatus.confirmed) &&
        _moveInPassed(booking.moveInDate);
    final showCounterRow = asHost &&
        (booking.status == BookingStatus.requested ||
            booking.status == BookingStatus.pending) &&
        booking.listingNegotiable;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(color: p.surface, border: Border(top: BorderSide(color: p.line))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showCounterRow) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => run(_ActionKind.counterOffer),
                  icon: const Icon(Icons.local_offer_outlined, size: 18),
                  label: Text(booking.counterPrice != null
                      ? 'Update best price (${formatRs(booking.counterPrice!)})'
                      : 'Provide best price (counter-offer)'),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (showNoShowRow) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => run(_ActionKind.markNoShow),
                  icon: const Icon(Icons.person_off_outlined, size: 18),
                  label: const Text('Mark as no-show'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    foregroundColor: p.error,
                    side: BorderSide(color: p.error.withValues(alpha: 0.4)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(children: children),
          ],
        ),
      ),
    );
  }

  String _primaryLabel(_ActionKind kind, BookingDetail b) => switch (kind) {
        _ActionKind.pay => 'Pay',
        _ActionKind.navigate => 'Navigate',
        _ActionKind.findAnother => 'Find another place',
        _ActionKind.accept => 'Accept',
        _ActionKind.acceptCounter =>
          'Accept ${booking.counterPrice != null ? formatRs(booking.counterPrice!) : 'offer'}',
        _ActionKind.checkIn => asHost ? 'Check guest in' : 'Check in',
        _ActionKind.checkOut => asHost ? 'Check guest out' : 'Check out',
        _ActionKind.leaveReview => 'Leave a review',
        _ => 'Continue',
      };

  String _secondaryLabel(_ActionKind kind) => switch (kind) {
        _ActionKind.cancelRequest => 'Cancel Request',
        _ActionKind.messageHost => 'Message host',
        _ActionKind.callHost => 'Call host',
        _ActionKind.decline => 'Decline',
        _ActionKind.messageGuest => 'Message guest',
        _ActionKind.callGuest => 'Call guest',
        _ActionKind.markNoShow => "Guest didn't arrive",
        _ActionKind.checkOut => asHost ? 'Check guest out' : 'Check out',
        _ => '',
      };

  IconData _actionIcon(_ActionKind kind) => switch (kind) {
        _ActionKind.pay => Icons.payments_outlined,
        _ActionKind.navigate => Icons.navigation_rounded,
        _ActionKind.findAnother => Icons.search_rounded,
        _ActionKind.accept => Icons.check_rounded,
        _ActionKind.acceptCounter => Icons.check_rounded,
        _ActionKind.checkIn => Icons.how_to_reg_rounded,
        _ActionKind.checkOut => Icons.logout_rounded,
        _ActionKind.leaveReview => Icons.rate_review_outlined,
        _ => Icons.arrow_forward_rounded,
      };

  Future<void> _handleAction(BuildContext context, WidgetRef ref, _ActionKind kind) async {
    switch (kind) {
      case _ActionKind.navigate:
        await _navigateToBooking(context, ref, booking);
        return;
      case _ActionKind.findAnother:
        context.go(AppRoutes.search);
        return;
      case _ActionKind.counterOffer:
        final price = await showDialog<num>(
          context: context,
          builder: (_) => _CounterOfferDialog(
            initialPrice: booking.counterPrice ?? booking.offeredPrice ?? booking.monthlyRent,
          ),
        );
        if (price == null || price <= 0) return;
        onBusy(true);
        final res = await ref.read(counterOfferBookingProvider)(booking.id, price);
        onBusy(false);
        if (!context.mounted) return;
        res.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message))),
          (_) async {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Counter-offer sent to guest')));
            await onReload();
          },
        );
        return;
      case _ActionKind.acceptCounter:
        final counter = booking.counterPrice;
        final ok = await _confirm(
          context,
          title: 'Accept counter-offer?',
          message: counter != null
              ? 'Accept the host\'s offer of ${formatRs(counter)}? This becomes your agreed rent.'
              : 'Accept the host\'s counter-offer? This becomes your agreed rent.',
          confirmLabel: 'Accept offer',
        );
        if (ok != true) return;
        onBusy(true);
        final res = await ref.read(acceptCounterOfferBookingProvider)(booking.id);
        onBusy(false);
        if (!context.mounted) return;
        res.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message))),
          (_) async {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(counter != null
                    ? 'Counter-offer accepted at ${formatRs(counter)}'
                    : 'Counter-offer accepted!'),
              ),
            );
            await onReload();
          },
        );
        return;
      case _ActionKind.accept:
        final offer = booking.offeredPrice;
        final ok = await _confirm(
          context,
          title: offer != null ? 'Accept this offer?' : 'Accept request?',
          message: offer != null
              ? 'Accept the guest\'s offer of ${formatRs(offer)}? The guest will be able to pay the booking fee after you accept.'
              : 'The guest will be able to pay the booking fee after you accept.',
          confirmLabel: offer != null ? 'Accept offer' : 'Accept',
        );
        if (ok != true) return;
        onBusy(true);
        final res = await ref.read(acceptBookingProvider)(booking.id);
        onBusy(false);
        if (!context.mounted) return;
        res.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message))),
          (_) async {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(offer != null
                    ? 'Offer accepted at ${formatRs(offer)}'
                    : 'Request accepted'),
              ),
            );
            await onReload();
          },
        );
        return;
      case _ActionKind.decline:
        final isRequested = booking.status == BookingStatus.requested || booking.status == BookingStatus.pending;
        final reason = await showDialog<String>(
          context: context,
          builder: (_) => _RejectReasonDialog(
            title: isRequested ? 'Decline request' : 'Cancel booking',
            confirmLabel: isRequested ? 'Decline' : 'Cancel booking',
          ),
        );
        if (reason == null) return;
        onBusy(true);
        final res = isRequested
            ? await ref.read(rejectBookingProvider)(booking.id, reason)
            : await ref.read(cancelBookingProvider)(booking.id, reason);
        onBusy(false);
        if (!context.mounted) return;
        res.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message))),
          (_) async {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isRequested ? 'Request declined' : 'Booking rejected')));
            await onReload();
          },
        );
        return;
      case _ActionKind.checkIn:
        final ok = await _confirm(
          context,
          title: asHost ? 'Check guest in?' : 'Check in now?',
          message: asHost
              ? 'Confirm the guest has arrived.'
              : 'Confirm that you have arrived at ${booking.listingTitle}.',
          confirmLabel: 'Check in',
        );
        if (ok != true) return;
        onBusy(true);
        final res = await ref.read(checkInGuestProvider)(booking.id);
        onBusy(false);
        if (!context.mounted) return;
        res.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message))),
          (_) async {
            await onReload();
            if (!context.mounted) return;
            if (asHost) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guest checked in')));
            } else {
              final reviewNow = await showDialog<bool>(
                context: context,
                builder: (dCtx) => AlertDialog(
                  title: const Text('Enjoy your stay!'),
                  content: Text(
                    'You\u2019re checked in at ${booking.listingTitle}. Would you like to leave a review about your experience?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dCtx).pop(false),
                      child: const Text('Later'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(dCtx).pop(true),
                      child: const Text('Leave a review'),
                    ),
                  ],
                ),
              );
              if (reviewNow == true && context.mounted) {
                final submitted = await ReviewSheet.show(
                  context,
                  bookingId: booking.id,
                  listingId: booking.listingId,
                  listingTitle: booking.listingTitle,
                );
                if (submitted == true) await onReload();
              }
            }
          },
        );
        return;
      case _ActionKind.checkOut:
        final ok = await _confirm(
          context,
          title: asHost ? 'Check guest out?' : 'Check out?',
          message: asHost
              ? 'Mark this stay as checked out for your records.'
              : 'Mark your stay at ${booking.listingTitle} as checked out.',
          confirmLabel: 'Check out',
        );
        if (ok != true) return;
        onBusy(true);
        final res = await ref.read(completeBookingProvider)(booking.id);
        onBusy(false);
        if (!context.mounted) return;
        res.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message))),
          (_) async {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(asHost ? 'Guest checked out' : 'Checked out')),
            );
            await onReload();
          },
        );
        return;
      case _ActionKind.leaveReview:
        final submitted = await ReviewSheet.show(
          context,
          bookingId: booking.id,
          listingId: booking.listingId,
          listingTitle: booking.listingTitle,
        );
        if (submitted == true) await onReload();
        return;
      case _ActionKind.pay:
        await _showPayMethodSheet(
          context,
          ref,
          booking: booking,
          onBusy: onBusy,
          onReload: onReload,
        );
        return;
      case _ActionKind.cancelRequest:
        await _confirmAndCancel(context, ref, asHost: asHost, bookingId: booking.id, onBusy: onBusy, onReload: onReload);
        return;
      case _ActionKind.callHost:
        final phone = (booking.ownerPhone ?? '').trim();
        if (phone.isNotEmpty) {
          await launchContactUri(context, Uri(scheme: 'tel', path: phone), 'Could not open phone dialer.');
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Host contact is not available.')));
        }
        return;
      case _ActionKind.callGuest:
        final phone = (booking.guestPhone ?? '').trim();
        if (phone.isNotEmpty) {
          await launchContactUri(context, Uri(scheme: 'tel', path: phone), 'Could not open phone dialer.');
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guest contact is not available.')));
        }
        return;
      case _ActionKind.messageHost:
      case _ActionKind.messageGuest:
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Messaging is not available yet.')));
        return;
      case _ActionKind.markNoShow:
        final ok = await _confirm(context,
            title: 'Mark guest as no-show?',
            message: 'Use this only if the guest did not arrive. This action cannot be undone.',
            confirmLabel: 'Mark no-show',
            destructive: true);
        if (ok != true) return;
        onBusy(true);
        final res = await ref.read(markNoShowProvider)(booking.id);
        onBusy(false);
        if (!context.mounted) return;
        res.fold(
          (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message))),
          (_) async {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booking marked as no-show')));
            await onReload();
          },
        );
        return;
    }
  }
}

Future<bool?> _confirm(BuildContext context, {required String title, required String message, required String confirmLabel, bool destructive = false}) {
  final p = context.palette;
  return showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, style: Theme.of(ctx).textTheme.bodyMedium),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx, false), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), child: const Text('Go back'))),
            const SizedBox(width: 12),
            Expanded(child: FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: destructive ? p.error : null), child: Text(confirmLabel))),
          ]),
        ]),
      ),
    ),
  );
}

Future<void> _confirmAndCancel(BuildContext context, WidgetRef ref, {required bool asHost, required String bookingId, required ValueChanged<bool> onBusy, required Future<void> Function() onReload}) async {
  final reason = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CancelReasonSheet(asHost: asHost, bookingId: bookingId),
  );
  if (reason == null || reason.trim().isEmpty || !context.mounted) return;
  onBusy(true);
  final res = await ref.read(cancelBookingProvider)(bookingId, reason.trim());
  onBusy(false);
  if (!context.mounted) return;
  res.fold(
    (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message))),
    (_) async {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(asHost ? 'Booking cancelled' : 'Request cancelled')));
      await onReload();
    },
  );
}

Future<void> _showPayMethodSheet(
  BuildContext context,
  WidgetRef ref, {
  required BookingDetail booking,
  required ValueChanged<bool> onBusy,
  required Future<void> Function() onReload,
}) async {
  final deposit = booking.securityDepositAmount ?? 0;
  final platformFee = booking.platformFeeAmount ?? 0;
  final upfrontDue = deposit + platformFee;
  const khaltiEnabled = AppConfig.khaltiEnabled;
  final canPayKhalti = khaltiEnabled && upfrontDue > 0;

  final chosen = await showModalBottomSheet<PaymentMethod>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) {
      PaymentMethod selected =
          (booking.paymentMethod == PaymentMethod.khalti && canPayKhalti)
              ? PaymentMethod.khalti
              : PaymentMethod.cash;
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final p = ctx.palette;
          final t = Theme.of(ctx).textTheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Choose payment method', style: t.titleLarge),
                const SizedBox(height: 6),
                Text(
                  upfrontDue > 0
                      ? 'Upfront due (security deposit + platform fee): ${formatRs(upfrontDue)}.'
                      : 'No security deposit or platform fee due upfront.',
                  style: t.bodyMedium?.copyWith(color: p.muted),
                ),
                const SizedBox(height: 16),
                _PaymentOptionTile(
                  selected: selected == PaymentMethod.cash,
                  enabled: true,
                  onTap: () => setSheetState(() => selected = PaymentMethod.cash),
                  leading: Icon(Icons.payments_outlined, color: p.ink),
                  title: 'Cash on door',
                  subtitle: 'Pay directly to the host at check-in',
                ),
                const SizedBox(height: 8),
                _PaymentOptionTile(
                  selected: selected == PaymentMethod.khalti,
                  enabled: canPayKhalti,
                  onTap: () => setSheetState(() => selected = PaymentMethod.khalti),
                  leading: Opacity(
                    opacity: canPayKhalti ? 1 : 0.45,
                    child: Image.asset(
                      'assets/khalti/khalti-logo.png',
                      width: 24,
                      height: 24,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: 'Khalti',
                  subtitle: !khaltiEnabled
                      ? 'Unavailable right now'
                      : (upfrontDue <= 0
                          ? 'No upfront deposit or fee due'
                          : 'Pay ${formatRs(upfrontDue)} with Khalti'),
                  badge: khaltiEnabled ? null : 'Coming soon',
                ),
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.pop(ctx, selected),
                  child: Text(
                    selected == PaymentMethod.khalti
                        ? 'Pay ${formatRs(upfrontDue)} with Khalti'
                        : 'Confirm cash on door',
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );

  if (chosen == null || !context.mounted) return;
  if (chosen == PaymentMethod.khalti) {
    final paid = await PayBookingSheet.show(context, booking);
    if (!context.mounted) return;
    // Reload even when payment failed: an expired payment window now persists
    // as EXPIRED on the booking and the screen must reflect it.
    await onReload();
    if (!context.mounted || paid != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment successful. Your booking is confirmed.')),
    );
    return;
  }

  onBusy(true);
  final res = await ref.read(confirmBookingProvider)(booking.id);
  onBusy(false);
  if (!context.mounted) return;
  res.fold(
    (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.displayMessage))),
    (_) async {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking confirmed. Pay cash when you arrive.')),
      );
      await onReload();
    },
  );
}

class _CounterOfferDialog extends StatefulWidget {
  const _CounterOfferDialog({this.initialPrice});
  final num? initialPrice;

  @override
  State<_CounterOfferDialog> createState() => _CounterOfferDialogState();
}

class _CounterOfferDialogState extends State<_CounterOfferDialog> {
  late final TextEditingController _price = TextEditingController(
    text: widget.initialPrice?.toStringAsFixed(0) ?? '',
  );
  bool _error = false;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _submit() {
    final value = num.tryParse(_price.text.trim());
    if (value == null || value <= 0) {
      setState(() => _error = true);
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Send your best price'),
      content: TextField(
        controller: _price,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Best price (Rs)',
          border: const OutlineInputBorder(),
          errorText: _error ? 'Enter a valid price' : null,
        ),
        onChanged: (_) {
          if (_error) setState(() => _error = false);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Send offer')),
      ],
    );
  }
}

class _CancelReasonSheet extends ConsumerStatefulWidget {
  const _CancelReasonSheet({required this.asHost, required this.bookingId});
  final bool asHost;
  final String bookingId;

  @override
  ConsumerState<_CancelReasonSheet> createState() => _CancelReasonSheetState();
}

class _CancelReasonSheetState extends ConsumerState<_CancelReasonSheet> {
  final _reason = TextEditingController();
  bool _error = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _reason.text.trim();
    if (text.isEmpty) {
      setState(() => _error = true);
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final previewAsync = ref.watch(cancellationPreviewProvider(widget.bookingId));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.asHost ? 'Cancel booking?' : 'Cancel request?', style: t.titleLarge),
            const SizedBox(height: 8),
            Text(
              widget.asHost
                  ? 'This will cancel the booking. The guest may be refunded depending on the booking fee status. This action can affect your hosting record.'
                  : 'You can cancel before check-in. If the booking fee was paid, refund rules may apply.',
              style: t.bodyMedium,
            ),
            previewAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(minHeight: 2),
              ),
              error: (_, __) => const SizedBox.shrink(),
              data: (preview) {
                if (!preview.paidOnline) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estimated refund: ${formatRs(preview.guestRefundAmount)} (${preview.refundPercent}%)',
                        style: t.titleSmall?.copyWith(color: p.ink),
                      ),
                      if (preview.hostPayoutAmount > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Host payout: ${formatRs(preview.hostPayoutAmount)}',
                          style: t.bodySmall?.copyWith(color: p.muted),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        preview.message,
                        style: t.bodySmall?.copyWith(color: p.body),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _reason,
              maxLines: 3,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Reason',
                hintText: widget.asHost ? 'Tell the guest why you are cancelling' : 'Tell the host why you are cancelling',
                errorText: _error ? 'Please add a reason' : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) {
                if (_error) setState(() => _error = false);
              },
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  child: const Text('Go back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: _destructiveRed,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(widget.asHost ? 'Cancel booking' : 'Cancel request'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog({this.title = 'Decline request', this.confirmLabel = 'Decline'});
  final String title;
  final String confirmLabel;

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _reason = TextEditingController();
  bool _error = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _reason.text.trim();
    if (text.isEmpty) {
      setState(() => _error = true);
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _reason,
        maxLines: 3,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: 'Reason (required)',
          errorText: _error ? 'Please add a reason' : null,
        ),
        onChanged: (_) {
          if (_error) setState(() => _error = false);
        },
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
        TextButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Location / privacy section.
class _LocationSection extends ConsumerWidget {
  const _LocationSection({required this.booking, required this.asHost});
  final BookingDetail booking;
  final bool asHost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final b = booking;
    final area = b.listingAddress == null ? null : publicArea(b.listingAddress!);

    Widget card({required List<Widget> children}) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(AppRadii.card), border: Border.all(color: p.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        );

    final unlocked = b.status.unlocksLocation;
    if (!unlocked) {
      final closed = b.status.tone == BookingTone.negative;
      final isCash = b.bookingFeeStatus == BookingFeeStatus.notRequired;
      return card(children: [
        Row(children: [
          Icon(Icons.lock_outline_rounded, color: p.muted),
          const SizedBox(width: 10),
          Expanded(child: Text('Location & contact', style: t.titleMedium)),
        ]),
        const SizedBox(height: 8),
        if (area != null) Text(area, style: t.bodyMedium?.copyWith(color: p.ink)),
        const SizedBox(height: 6),
        Text(
          closed
              ? 'Exact address and contact are not shared for closed bookings.'
              : (isCash
                  ? 'Exact address and contact unlock once the booking is confirmed.'
                  : 'Exact address and contact unlock after the booking fee is paid.'),
          style: t.bodySmall?.copyWith(color: p.muted),
        ),
      ]);
    }

    Widget buildMapCard(double lat, double lng, String title, String address) {
      final point = LatLng(lat, lng);
      Future<void> openMap() => openBookingLocationInMaps(context, lat, lng);
      Future<void> navigate() async {
        final opened = await launchGoogleMapsDirections(lat, lng);
        if (!opened && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open Google Maps.')));
        }
      }

      return Container(
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(AppRadii.card), border: Border.all(color: p.line)),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 180,
            child: Stack(children: [
              Positioned.fill(child: IgnorePointer(child: AppMap(center: point, zoom: 16, interactive: false, markers: [pinMarker(point, p.primary)]))),
              Positioned.fill(child: Material(color: Colors.transparent, child: InkWell(onTap: openMap))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.lock_open_rounded, size: 18, color: p.verified),
                const SizedBox(width: 8),
                Text('Exact address', style: t.titleMedium),
              ]),
              const SizedBox(height: 6),
              Text(address, style: t.bodyLarge?.copyWith(color: p.ink)),
              const SizedBox(height: 12),
              Align(
                alignment: asHost ? Alignment.centerRight : Alignment.centerLeft,
                child: SizedBox(
                  width: asHost ? null : double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: navigate,
                    icon: const Icon(Icons.navigation_rounded),
                    label: const Text('Navigate'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      );
    }

    final bLat = b.listingLatitude;
    final bLng = b.listingLongitude;
    if (bLat != null && bLng != null && !(bLat == 0 && bLng == 0)) {
      return buildMapCard(bLat, bLng, b.listingTitle, b.listingAddress ?? b.listingTitle);
    }

    final listing = ref.watch(listingDetailProvider(b.listingId));
    return listing.when(
      loading: () => card(children: const [Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))]),
      error: (_, __) => card(children: [
        Text('Location', style: t.titleMedium),
        const SizedBox(height: 6),
        Text(b.listingAddress ?? 'Could not load the address.', style: t.bodyMedium),
      ]),
      data: (l) {
        if (!l.hasLocation) {
          final query = l.address.trim();
          return card(children: [
            Row(children: [
              Icon(Icons.lock_open_rounded, size: 18, color: p.verified),
              const SizedBox(width: 8),
              Text('Exact address', style: t.titleMedium),
            ]),
            const SizedBox(height: 6),
            Text(l.address, style: t.bodyLarge?.copyWith(color: p.ink)),
            if (query.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final opened = await launchGoogleMapsQuery(query);
                    if (!opened && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Could not open Google Maps.')),
                      );
                    }
                  },
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Open map'),
                ),
              ),
            ],
          ]);
        }
        return buildMapCard(l.latitude, l.longitude, l.title, l.address);
      },
    );
  }
}

class _SettlementCard extends StatelessWidget {
  const _SettlementCard({required this.booking, required this.asHost});
  final BookingDetail booking;
  final bool asHost;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final hasGuestRefund = booking.guestRefundStatus != SettlementStatus.none;
    final hasHostPayout = booking.hostPayoutStatus != SettlementStatus.none;

    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 130, child: Text(label, style: t.bodySmall?.copyWith(color: p.muted))),
            Expanded(child: Text(value, style: t.bodyMedium?.copyWith(color: p.ink))),
          ]),
        );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Payout & refund status', style: t.titleMedium),
          const SizedBox(height: 8),
          if (hasGuestRefund) ...[
            row('Guest refund', formatRs(booking.refundAmount ?? 0)),
            row('Refund status', booking.guestRefundStatus.label),
            if ((booking.guestRefundReference ?? '').isNotEmpty)
              row('Refund ref', booking.guestRefundReference!),
          ],
          if (hasHostPayout) ...[
            if (hasGuestRefund) const Divider(height: 16),
            row('Host payout', formatRs(booking.hostPayoutAmount ?? 0)),
            row('Payout status', booking.hostPayoutStatus.label),
            if ((booking.hostPayoutReference ?? '').isNotEmpty)
              row('Payout ref', booking.hostPayoutReference!),
            if (asHost && booking.hostPayoutStatus == SettlementStatus.pendingAdmin)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Make sure your Khalti/payout details are saved in Profile so admin can transfer your payout.',
                  style: t.bodySmall?.copyWith(color: p.muted),
                ),
              ),
          ],
          if ((booking.settlementNote ?? '').isNotEmpty) ...[
            const Divider(height: 16),
            row('Admin note', booking.settlementNote!),
          ],
        ],
      ),
    );
  }
}
