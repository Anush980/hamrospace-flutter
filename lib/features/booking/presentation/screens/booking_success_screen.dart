import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';

/// Shown after a booking request is sent.
class BookingSuccessScreen extends ConsumerWidget {
  const BookingSuccessScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final booking = ref.watch(bookingDetailProvider(bookingId)).valueOrNull;
    final isConfirmed = booking?.status == BookingStatus.confirmed || booking?.status == BookingStatus.paid;

    Widget step(IconData icon, String title, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: p.surfaceAlt, shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: p.ink),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t.titleSmall),
                const SizedBox(height: 2),
                Text(text, style: t.bodyMedium),
              ]),
            ),
          ]),
        );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.explore);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.elasticOut,
                      builder: (_, v, child) => Transform.scale(scale: v, child: child),
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(color: p.verifiedBg, shape: BoxShape.circle),
                        child: Icon(Icons.check_rounded, size: 52, color: p.verified),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(child: Text(isConfirmed ? 'Booking confirmed!' : 'Request sent!', style: t.headlineLarge)),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      isConfirmed
                          ? 'Contact details are unlocked. Please call the owner to confirm availability, then pay cash on door.'
                          : 'The host will review your request. We\u2019ll notify you as soon as they respond.',
                      style: t.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (booking != null) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(color: p.line),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(booking.listingTitle, style: t.titleMedium),
                        const SizedBox(height: 10),
                        if (booking.moveInDate != null)
                          _Row(Icons.event_outlined, 'Move-in ${formatDate(booking.moveInDate!)}'),
                        if (booking.numberOfGuests != null)
                          _Row(Icons.group_outlined, '${booking.numberOfGuests} guest${booking.numberOfGuests == 1 ? '' : 's'}'),
                        if (isConfirmed && (booking.ownerName ?? '').trim().isNotEmpty)
                          _Row(Icons.person_outline_rounded, 'Host: ${booking.ownerName!.trim()}'),
                        if (isConfirmed && (booking.ownerPhone ?? '').trim().isNotEmpty)
                          _Row(Icons.call_outlined, booking.ownerPhone!.trim()),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 28),
                  Text('What happens next', style: t.titleLarge),
                  const SizedBox(height: 14),
                  if (isConfirmed) ...[
                    step(Icons.lock_open_rounded, 'Contact details unlocked', 'You can see the address and owner contact in the booking.'),
                    step(Icons.call_rounded, 'Call owner to confirm', 'Call the owner to confirm availability. No in-app verification needed.'),
                    step(Icons.payments_outlined, 'Pay cash on door', 'No online payment needed. Pay the host directly when you arrive.'),
                  ] else ...[
                    step(Icons.hourglass_top_rounded, 'Host reviews your request', 'Most hosts respond within a day.'),
                    step(Icons.check_circle_outline_rounded, 'Host accepts', 'Once accepted, your booking is confirmed.'),
                    step(Icons.payments_outlined, 'Pay cash on door', 'No online payment needed. Pay the host directly when you arrive.'),
                  ],
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(children: [
                AppButton(
                  label: 'View booking',
                  onPressed: () => context.pushReplacement(AppRoutes.booking(bookingId)),
                ),
                const SizedBox(height: 8),
                AppButton(
                  label: 'Keep exploring',
                  variant: AppButtonVariant.ghost,
                  onPressed: () => context.go(AppRoutes.explore),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          Icon(icon, size: 18, color: context.palette.muted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ]),
      );
}
