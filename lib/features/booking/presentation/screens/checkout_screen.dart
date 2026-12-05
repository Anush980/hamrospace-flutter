import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/app_text_field.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/util/listing_owner.dart';
import 'package:hamrospace/features/listing/presentation/widgets/listing_tile.dart';

/// Reserve flow: 1) review the request  2) choose how you'll pay  -> request sent.
/// Payments are not live on the backend yet: nothing is charged and the chosen method is
/// shown on the confirmation screen only.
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
  int _step = 0;
  DateTime? _moveIn;
  int _guests = 1;
  int _nights = 1;
  bool _rulesAccepted = false;
  bool _rulesError = false;
  bool _dateError = false;
  bool _loading = false;
  Failure? _failure;

  ListingDetail get l => widget.listing;
  bool get _isNightly => l.pricingType == PricingType.perNight;
  num get _due => l.rent * (_isNightly ? _nights : 1) + (l.deposit ?? 0);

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

  Future<void> _send() async {
    if (l.houseRules.isNotEmpty && !_rulesAccepted) {
      setState(() => _rulesError = true);
      return;
    }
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
    ));
    if (!mounted) return;
    switch (result) {
      case Success(:final data):
        ref.invalidate(myBookingsProvider);
        context.pushReplacement(AppRoutes.bookingSuccess(data.id));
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
                ListingTile(listing: l.toSummary()),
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
                  label: _step == 0 ? 'Continue' : 'Send booking request',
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
            Icon(Icons.event_outlined, color: p.accent),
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
          Icon(Icons.group_outlined, color: p.accent),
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
            Icon(Icons.nights_stay_outlined, color: p.accent),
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
      _PriceCard(listing: l, total: _due),
      const SizedBox(height: 16),
      const _Notice(
        icon: Icons.lock_outline_rounded,
        text: 'The exact address is shared once the host accepts and you pay the booking fee.',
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
              decoration: BoxDecoration(color: p.primarySoft, shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: p.primarySoftText),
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
      step(Icons.send_rounded, '1. You send the request', 'Nothing is charged yet.'),
      step(Icons.hourglass_top_rounded, '2. The host responds', 'You\u2019ll be notified as soon as they accept or decline.'),
      step(Icons.payments_outlined, '3. Pay the booking fee', 'Once accepted, pay with Khalti to secure the booking.'),
      step(Icons.lock_open_rounded, '4. Address unlocked', 'You get the exact address and host contact. The rest is paid at check-in.'),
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
          _Line('Estimated total', formatRs(_due), bold: true),
        ]),
      ),
    ]);
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.listing, required this.total});
  final ListingDetail listing;
  final num total;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = listing;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
      ),
      child: Column(children: [
        _Line('Rent ${l.pricingType.unit}', formatRs(l.rent)),
        if (l.deposit != null && l.deposit! > 0) _Line('Security deposit', formatRs(l.deposit!)),
        const _Line('Booking fee', 'Shown when accepted'),
        Divider(height: 1, color: p.line),
        _Line('Estimated due at move-in', formatRs(total), bold: true),
      ]),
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
