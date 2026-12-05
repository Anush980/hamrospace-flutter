import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';

class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking, this.onTap});
  final BookingSummary booking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
        boxShadow: [BoxShadow(color: p.shadow, blurRadius: 12, offset: const Offset(0, 2))],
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
                      child: Text(booking.listingTitle,
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                    ),
                    const SizedBox(width: 8),
                    _statusTag(p, booking.status),
                  ],
                ),
                const SizedBox(height: 10),
                if (booking.moveInDate != null)
                  _line(context, Icons.event_outlined, 'Move-in ${formatDate(booking.moveInDate!)}'),
                if (booking.monthlyRent != null)
                  _line(context, Icons.payments_outlined, '${formatRs(booking.monthlyRent!)} / month'),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  AppTag(booking.bookingFeeStatus.label),
                  if (booking.bookingFeeAmount != null && booking.bookingFeeAmount! > 0)
                    AppTag('Fee ${formatRs(booking.bookingFeeAmount!)}'),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(BuildContext context, IconData icon, String text) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        Icon(icon, size: 16, color: p.muted),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ]),
    );
  }

  Widget _statusTag(AppPalette p, BookingStatus s) {
    switch (s.tone) {
      case BookingTone.positive:
        return AppTag(s.label, verified: true);
      case BookingTone.negative:
        return AppTag(s.label, color: p.primarySoftText, background: p.primarySoft);
      case BookingTone.neutral:
        return AppTag(s.label);
    }
  }
}
