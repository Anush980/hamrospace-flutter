import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/presentation/screens/khalti_checkout_screen.dart';

/// Pay the booking fee with Khalti inside the app, then verify the payment.
///   POST /bookings/{id}/payments/initiate {gateway: khalti} -> redirectUrl
///   POST /payments/{paymentId}/verify
/// Pops with `true` once the payment is confirmed.
class PayBookingSheet extends ConsumerStatefulWidget {
  const PayBookingSheet({super.key, required this.booking});
  final BookingDetail booking;

  static Future<bool?> show(BuildContext context, BookingDetail booking) => showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        isDismissible: false,
        builder: (_) => PayBookingSheet(booking: booking),
      );

  @override
  ConsumerState<PayBookingSheet> createState() => _PayBookingSheetState();
}

class _PayBookingSheetState extends ConsumerState<PayBookingSheet> {
  PaymentInitiation? _payment; // set once the gateway page was requested
  bool _busy = false;
  Failure? _failure;
  String? _info;

  num get _fee => widget.booking.bookingFeeAmount ?? 0;

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _failure = null;
      _info = null;
    });
    final result = await ref.read(initiateBookingPaymentProvider)(widget.booking.id, PaymentGateway.khalti);
    if (!mounted) return;
    switch (result) {
      case Err(:final failure):
        setState(() {
          _busy = false;
          _failure = failure;
        });
      case Success(:final data):
        setState(() {
          _payment = data;
          _busy = false;
        });
        final url = data.redirectUrl;
        if (url != null && url.isNotEmpty) {
          await _openCheckout();
        } else if (AppConfig.useMockApi) {
          await _mockGateway(data);
        } else {
          setState(() => _failure = const Failure(
                type: FailureType.unknown,
                message: 'Could not open the Khalti payment page.',
              ));
        }
    }
  }

  /// Opens Khalti in a WebView. When it closes, check whether the payment went
  /// through; if the guest just backed out, keep the result quiet.
  Future<void> _openCheckout() async {
    final url = _payment?.redirectUrl;
    if (url == null || url.isEmpty) return;
    final completed = await KhaltiCheckoutScreen.open(context, url);
    if (!mounted) return;
    await _verify(auto: completed != true);
  }

  /// Demo mode only: a stand-in for the Khalti page.
  Future<void> _mockGateway(PaymentInitiation data) async {
    final pay = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('${data.gateway.label} (demo)'),
        content: Text('Pay ${formatRs(data.amount ?? _fee)} for the booking fee?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Pay')),
        ],
      ),
    );
    if (pay == true) await _verify();
  }

  Future<void> _verify({bool auto = false}) async {
    final payment = _payment;
    if (payment == null) return;
    setState(() {
      _busy = true;
      _failure = null;
      _info = null;
    });
    final result = await ref.read(verifyPaymentProvider)(payment.paymentId);
    if (!mounted) return;
    switch (result) {
      case Err(:final failure):
        setState(() {
          _busy = false;
          _failure = auto ? null : failure;
          _info = auto ? 'We could not confirm the payment yet. Tap "I\u2019ve paid" once you finish.' : null;
        });
      case Success(:final data):
        if (data.isPaid) {
          Navigator.of(context).pop(true);
        } else {
          setState(() {
            _busy = false;
            _info = data.message ??
                (data.status == PaymentStatus.failed || data.status == PaymentStatus.cancelled
                    ? 'The payment was not completed. You can try again.'
                    : 'The payment is still pending. Finish it on the ${payment.gateway.label} page, then tap "I\u2019ve paid".');
            if (data.status == PaymentStatus.failed || data.status == PaymentStatus.cancelled || data.status == PaymentStatus.expired) {
              _payment = null;
            }
          });
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final waiting = _payment != null;

    if (!AppConfig.khaltiEnabled) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text('Pay on door', style: t.headlineMedium)),
              IconButton(onPressed: () => Navigator.of(context).pop(false), icon: const Icon(Icons.close_rounded)),
            ]),
            const SizedBox(height: 8),
            Text('Online payment is disabled. Please pay cash directly to the host when you arrive.', style: t.bodyMedium),
            const SizedBox(height: 16),
            AppButton(label: 'Got it', onPressed: () => Navigator.of(context).pop(false)),
          ]),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Text('Pay booking fee', style: t.headlineMedium)),
            if (!_busy) IconButton(onPressed: () => Navigator.of(context).pop(false), icon: const Icon(Icons.close_rounded)),
          ]),
          const SizedBox(height: 4),
          Text(formatRs(_fee), style: t.headlineLarge?.copyWith(color: p.accent)),
          const SizedBox(height: 4),
          Text(
            'This secures your booking and unlocks the exact address. '
            '${widget.booking.amountDueAtCheckIn != null ? 'The rest, ${formatRs(widget.booking.amountDueAtCheckIn!)}, is paid at check-in.' : ''}',
            style: t.bodyMedium,
          ),
          if (widget.booking.paymentDueAt != null) ...[
            const SizedBox(height: 6),
            Text('Pay before ${formatDateTime(widget.booking.paymentDueAt!)}', style: t.bodySmall?.copyWith(color: p.error)),
          ],
          const SizedBox(height: 20),
          if (_failure != null) ...[ErrorBanner(_failure!.displayMessage), const SizedBox(height: 14)],
          if (_info != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.line)),
              child: Text(_info!, style: t.bodyMedium),
            ),
          ],
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.primarySoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.accent, width: 1.6),
            ),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/khalti/khalti-logo.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Khalti', style: t.titleSmall),
                  Text('Pay with your Khalti wallet', style: t.bodySmall),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          if (!waiting)
            AppButton(label: 'Pay ${formatRs(_fee)} with Khalti', loading: _busy, onPressed: _start)
          else ...[
            Text('Complete the payment in the Khalti page, then come back here.', style: t.bodyMedium),
            const SizedBox(height: 12),
            AppButton(label: 'I\u2019ve paid', loading: _busy, onPressed: _verify),
            const SizedBox(height: 6),
            AppButton(
              label: 'Open Khalti page',
              variant: AppButtonVariant.ghost,
              onPressed: _busy ? null : _openCheckout,
            ),
          ],
        ]),
      ),
    );
  }
}
