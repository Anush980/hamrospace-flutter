import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/presentation/widgets/pay_booking_sheet.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/util/listing_owner.dart';
import 'package:hamrospace/features/listing/presentation/widgets/listing_tile.dart';

/// Reserve flow: 1) review the request  2) choose how you'll pay  -> request sent.
/// Payments are not live on the backend yet: nothing is charged and the chosen method is
/// shown on the confirmation screen only.
const num _platformFee = 0;

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key, required this.listingId});
  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(listingDetailProvider(listingId));
    return async.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          failure: e is Failure ? e : const Failure(type: FailureType.unknown, message: 'Could not load this place.'),
          onRetry: () => ref.invalidate(listingDetailProvider(listingId)),
        ),
      ),
      data: (l) {
        final isOwner = isListingOwner(
          l,
          ref.watch(authControllerProvider.select((s) => s.user?.email)),
        );
        if (isOwner) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(
              icon: Icons.home_work_outlined,
              title: 'This is your listing',
              message: 'You can’t book your own place. Use Edit on the listing page to change it.',
            ),
          );
        }
        return _CheckoutBody(listing: l);
      },
    );
  }
}

class _CheckoutBody extends ConsumerStatefulWidget {
  const _CheckoutBody({required this.listing});
  final ListingDetail listing;

  @override
  ConsumerState<_CheckoutBody> createState() => _CheckoutBodyState();
}

class _CheckoutBodyState extends ConsumerState<_CheckoutBody> {
  final _notes = TextEditingController();
  final _offerPrice = TextEditingController();
  int _step = 0;
  DateTime? _moveIn;
  int _guests = 1;
  int _nights = 1;
  bool _rulesAccepted = false;
  bool _rulesError = false;
  bool _dateError = false;
  bool _loading = false;
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  Failure? _failure;

  ListingDetail get l => widget.listing;
  bool get _isNightly => l.pricingType == PricingType.perNight;
  bool get _isDirect => l.bookingMode != BookingMode.request;

  /// The guest's proposed price when the listing accepts offers.
  num? get _offer {
    if (_isDirect || !l.negotiable) return null;
    final v = num.tryParse(_offerPrice.text.trim());
    return (v != null && v > 0) ? v : null;
  }

  /// Rent is paid to the host after move-in, so only the security deposit
  /// (plus any platform fee) is due up front.
  num get _moveInDue => (l.deposit ?? 0) + _platformFee;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  DateTime get _firstDate {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final from = l.availableFrom;
    final d = (from != null && from.isAfter(tomorrow)) ? from : tomorrow;
    return DateTime(d.year, d.month, d.day);
  }

  Future<void> _pickDate() async {
    final first = _firstDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveIn ?? first,
      firstDate: first,
      lastDate: first.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _moveIn = picked;
        _dateError = false;
      });
    }
  }

  void _continue() {
    FocusScope.of(context).unfocus();
    if (_moveIn == null) {
      setState(() => _dateError = true);
      return;
    }
    setState(() => _step = 1);
  }

  Future<PaymentMethod?> _promptPaymentMethod() async {
    return showModalBottomSheet<PaymentMethod>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) {
        PaymentMethod selected = _paymentMethod;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final p = ctx.palette;
            final t = Theme.of(ctx).textTheme;
            const khaltiOn = AppConfig.khaltiEnabled;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Choose payment method', style: t.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    _isDirect
                        ? 'Select how you would like to pay before confirming.'
                        : 'Select how you would like to pay once the host accepts.',
                    style: t.bodyMedium?.copyWith(color: p.muted),
                  ),
                  const SizedBox(height: 16),
                  _PaymentChoiceTile(
                    title: 'Cash on door',
                    subtitle: 'Pay at check-in directly to the host',
                    icon: Icons.payments_outlined,
                    selected: selected == PaymentMethod.cash,
                    onTap: () => setSheetState(() => selected = PaymentMethod.cash),
                  ),
                  const SizedBox(height: 8),
                  _PaymentChoiceTile(
                    title: 'Khalti',
                    subtitle: khaltiOn
                        ? 'Pay upfront (${formatRs(_moveInDue)} security deposit + platform fee)'
                        : 'Unavailable right now',
                    icon: Icons.account_balance_wallet_outlined,
                    selected: selected == PaymentMethod.khalti,
                    enabled: khaltiOn,
                    onTap: khaltiOn
                        ? () => setSheetState(() => selected = PaymentMethod.khalti)
                        : null,
                  ),
                  const SizedBox(height: 18),
                  AppButton(
                    label: selected == PaymentMethod.khalti && _isDirect
                        ? 'Continue to Khalti (${formatRs(_moveInDue)})'
                        : (_isDirect ? 'Confirm booking' : 'Send booking request'),
                    onPressed: () => Navigator.pop(ctx, selected),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _send() async {
    if (l.houseRules.isNotEmpty && !_rulesAccepted) {
      setState(() => _rulesError = true);
      return;
    }
    final chosen = await _promptPaymentMethod();
    if (chosen == null || !mounted) return;
    _paymentMethod = chosen;

    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await ref.read(createBookingProvider)(BookingCreateParams(
      listingId: l.id,
      moveInDate: _moveIn!,
      numberOfGuests: _guests,
      notes: _notes.text,
      numberOfNights: _isNightly ? _nights : null,
      houseRulesAccepted: l.houseRules.isEmpty ? null : true,
      paymentMethod: chosen,
      offeredPrice: _offer,
    ));
    if (!mounted) return;
    switch (result) {
      case Success(:final data):
        ref.invalidate(myBookingsProvider);
        if (chosen == PaymentMethod.khalti &&
            data.status == BookingStatus.accepted &&
            data.bookingFeeStatus == BookingFeeStatus.pending) {
          setState(() => _loading = false);
          final paid = await PayBookingSheet.show(context, data);
          if (!mounted) return;
          if (paid == true) {
            context.pushReplacement(AppRoutes.bookingSuccess(data.id));
          } else {
            context.pushReplacement(AppRoutes.booking(data.id));
          }
        } else {
          context.pushReplacement(AppRoutes.bookingSuccess(data.id));
        }
      case Err(:final failure):
        setState(() {
          _loading = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 0);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_step == 0 ? 'Review your request' : 'Agree & send'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _loading ? null : () => _step == 0 ? context.pop() : setState(() => _step = 0),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(value: (_step + 1) / 2, minHeight: 4),
          ),
        ),
        body: Column(children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Step ${_step + 1} of 2', style: t.labelSmall),
                const SizedBox(height: 12),
                ListingTile(listing: l.toSummary(), showBadges: false),
                const SizedBox(height: 20),
                if (_step == 0) _detailsStep(p, t) else _confirmStep(p, t),
              ]),
            ),
          ),
          Container(
            decoration: BoxDecoration(color: p.surface, border: Border(top: BorderSide(color: p.line))),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: AppButton(
                  label: _step == 0 ? 'Continue' : (_isDirect ? 'Confirm booking' : 'Send booking request'),
                  loading: _loading,
                  onPressed: _step == 0 ? _continue : _send,
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // ---------------- step 1 ----------------

  Widget _detailsStep(AppPalette p, TextTheme t) {
    final maxGuests = l.maxGuests ?? 10;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Your move-in', style: t.titleLarge),
      const SizedBox(height: 12),
      InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _pickDate,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _dateError ? p.error : p.inputBorder),
          ),
          child: Row(children: [
            Icon(Icons.event_outlined, color: p.ink),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Move-in date', style: t.bodySmall),
                Text(_moveIn == null ? 'Choose a date' : formatDate(_moveIn!),
                    style: t.titleSmall?.copyWith(color: _moveIn == null ? p.muted : p.ink)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ]),
        ),
      ),
      if (_dateError)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text('Pick your move-in date', style: t.bodySmall?.copyWith(color: p.error)),
        ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.inputBorder),
        ),
        child: Row(children: [
          Icon(Icons.group_outlined, color: p.ink),
          const SizedBox(width: 12),
          Expanded(child: Text('Guests', style: t.titleSmall)),
          IconButton.outlined(
            onPressed: _guests <= 1 ? null : () => setState(() => _guests--),
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(width: 40, child: Text('$_guests', textAlign: TextAlign.center, style: t.titleMedium)),
          IconButton.outlined(
            onPressed: _guests >= maxGuests ? null : () => setState(() => _guests++),
            icon: const Icon(Icons.add_rounded),
          ),
        ]),
      ),
      if (_isNightly) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.inputBorder),
          ),
          child: Row(children: [
            Icon(Icons.nights_stay_outlined, color: p.ink),
            const SizedBox(width: 12),
            Expanded(child: Text('Nights', style: t.titleSmall)),
            IconButton.outlined(
              onPressed: _nights <= 1 ? null : () => setState(() => _nights--),
              icon: const Icon(Icons.remove_rounded),
            ),
            SizedBox(width: 40, child: Text('$_nights', textAlign: TextAlign.center, style: t.titleMedium)),
            IconButton.outlined(
              onPressed: _nights >= 60 ? null : () => setState(() => _nights++),
              icon: const Icon(Icons.add_rounded),
            ),
          ]),
        ),
      ],
      if (!_isDirect && l.negotiable) ...[
        const SizedBox(height: 16),
        AppTextField(
          label: 'Your offer price (optional)',
          controller: _offerPrice,
          hint: 'Listed at ${formatRs(l.rent)} — propose your price',
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
      ],
      const SizedBox(height: 20),
      AppTextField(
        label: 'Message to the host (optional)',
        controller: _notes,
        hint: 'Tell the host a little about yourself and your plans',
        maxLines: 3,
      ),
      const SizedBox(height: 28),
      Text('Price details', style: t.titleLarge),
      const SizedBox(height: 12),
      _PriceCard(listing: l, total: _moveInDue, offeredPrice: _offer),
      const SizedBox(height: 16),
      _Notice(
        icon: Icons.lock_outline_rounded,
        text: _isDirect
            ? 'Exact address and contact details are shared immediately after you confirm.'
            : (AppConfig.khaltiEnabled
                ? 'The exact address is shared once the host accepts and you pay the booking fee.'
                : 'Exact address and contact details are shared once the host accepts your request.'),
      ),
    ]);
  }

  // ---------------- step 2 ----------------

  Widget _confirmStep(AppPalette p, TextTheme t) {
    Widget step(IconData icon, String title, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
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

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_failure != null) ...[ErrorBanner(_failure!.displayMessage), const SizedBox(height: 16)],
      Text('How it works', style: t.titleLarge),
      const SizedBox(height: 14),
      if (_isDirect) ...[
        step(Icons.lock_open_rounded, '1. Contact shared instantly', 'You get the owner contact/address after booking.'),
        step(Icons.call_rounded, '2. Call to confirm availability', 'Call the owner to confirm your booking. No in-app verification needed.'),
        step(Icons.payments_outlined, '3. Pay cash on door', 'No online payment now. Pay the host directly when you arrive.'),
      ] else ...[
        step(Icons.send_rounded, '1. You send the request', 'Nothing is charged yet.'),
        step(Icons.hourglass_top_rounded, '2. The host responds', 'You\u2019ll be notified as soon as they accept or decline.'),
        step(Icons.payments_outlined, '3. Choose how to pay', AppConfig.khaltiEnabled ? 'After the host accepts, choose cash or Khalti and confirm your booking.' : 'After the host accepts, confirm your booking and pay cash on door.'),
        step(Icons.lock_open_rounded, '4. Contact details unlocked', 'You get the exact address and host contact after confirmation.'),
      ],
      const SizedBox(height: 10),
      if (l.houseRules.isNotEmpty) ...[
        Text('House rules', style: t.titleLarge),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: _rulesError ? p.error : p.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final r in l.houseRules)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.check_rounded, size: 18, color: p.muted),
                  const SizedBox(width: 10),
                  Expanded(child: Text(r, style: t.bodyLarge)),
                ]),
              ),
            const Divider(height: 20),
            InkWell(
              onTap: () => setState(() {
                _rulesAccepted = !_rulesAccepted;
                _rulesError = false;
              }),
              child: Row(children: [
                Checkbox(
                  value: _rulesAccepted,
                  onChanged: (v) => setState(() {
                    _rulesAccepted = v ?? false;
                    _rulesError = false;
                  }),
                ),
                Expanded(child: Text('I agree to the house rules', style: t.titleSmall)),
              ]),
            ),
          ]),
        ),
        if (_rulesError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text('Please agree to the house rules to continue.', style: t.bodySmall?.copyWith(color: p.error)),
          ),
        const SizedBox(height: 20),
      ],
      Text('Your request', style: t.titleLarge),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(color: p.line),
        ),
        child: Column(children: [
          _Line('Move-in', _moveIn == null ? '-' : formatDate(_moveIn!)),
          _Line('Guests', '$_guests'),
          if (_isNightly) _Line('Nights', '$_nights'),
        ]),
      ),
      const SizedBox(height: 24),
      Text('Price details', style: t.titleLarge),
      const SizedBox(height: 12),
      _PriceCard(listing: l, total: _moveInDue, offeredPrice: _offer),
    ]);
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.listing, required this.total, this.offeredPrice});
  final ListingDetail listing;
  final num total;
  final num? offeredPrice;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = listing;
    final hasDeposit = l.deposit != null && l.deposit! > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Rent (and the guest's offer, when there is one) in a single card.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: p.line),
          ),
          child: Column(children: [
            _Line('Rent ${l.pricingType.unit}', formatRs(l.rent)),
            if (offeredPrice != null)
              _Line('Your offer price', formatRs(offeredPrice!)),
          ]),
        ),
        const SizedBox(height: 10),
        // What is actually due up front.
        Container(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          decoration: BoxDecoration(
            color: p.surfaceAlt,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: p.line),
          ),
          child: Column(children: [
            if (hasDeposit) _Line('Security deposit', formatRs(l.deposit!)),
            _Line('Platform fee', formatRs(_platformFee)),
            Divider(height: 1, color: p.line),
            _Line('Estimated due at move-in', formatRs(total), bold: true),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 2, right: 2),
              child: Text(
                'Rent is paid to the host after move-in.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: p.muted),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Expanded(child: Text(label, style: bold ? t.titleSmall : t.bodyLarge)),
        Text(value, style: (bold ? t.titleSmall : t.bodyLarge)?.copyWith(color: p.ink, fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
      ]),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: p.muted),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ]),
    );
  }
}

class _PaymentChoiceTile extends StatelessWidget {
  const _PaymentChoiceTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    this.enabled = true,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.card),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: selected ? p.ink : p.line, width: selected ? 1.5 : 1),
          ),
          child: Row(children: [
            Icon(icon, color: p.ink),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t.titleSmall),
                Text(subtitle, style: t.bodySmall?.copyWith(color: p.muted)),
              ]),
            ),
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? p.ink : p.muted,
            ),
          ]),
        ),
      ),
    );
  }
}
