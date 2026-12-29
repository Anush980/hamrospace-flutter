import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/report_sheet.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/home/presentation/widgets/nearby_card.dart';
import 'package:hamrospace/features/listing/data/datasources/listing_remote_data_source.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/screens/listing_photo_viewer_screen.dart';
import 'package:hamrospace/features/listing/presentation/util/listing_owner.dart';
import 'package:hamrospace/features/listing/presentation/widgets/amenity_icons.dart';
import 'package:hamrospace/features/listing/presentation/widgets/location_card.dart';
import 'package:hamrospace/features/recommendation/domain/entities/recommendation.dart';
import 'package:hamrospace/features/recommendation/presentation/providers/recommendation_providers.dart';
import 'package:hamrospace/features/review/presentation/providers/review_providers.dart';
import 'package:hamrospace/features/review/presentation/widgets/review_card.dart';
import 'package:hamrospace/features/review/presentation/widgets/review_sheet.dart';
import 'package:hamrospace/features/saved/presentation/providers/saved_providers.dart';
import 'package:hamrospace/features/inquiry/domain/entities/inquiry.dart';
import 'package:hamrospace/features/inquiry/presentation/providers/inquiry_providers.dart';
import 'package:hamrospace/features/question/presentation/widgets/listing_questions_section.dart';

/// Public listing page. Guests see the area only; the exact address unlocks after a booking is
/// accepted. "Reserve" opens the checkout (details, then payment).
class ListingDetailScreen extends ConsumerWidget {
  const ListingDetailScreen({super.key, required this.id, this.focusQuestions = false});
  final String id;

  /// Opened from a Q&A notification: scroll straight to the questions section.
  final bool focusQuestions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(listingDetailProvider(id));
    return Scaffold(
      body: async.when(
        loading: () => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.explore);
                }
              },
            ),
          ),
          body: const LoadingView(),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.explore);
                }
              },
            ),
          ),
          body: ErrorView(
            failure: e is Failure
                ? e
                : const Failure(
                    type: FailureType.unknown,
                    message: 'Could not load this place.'),
            onRetry: () => ref.invalidate(listingDetailProvider(id)),
          ),
        ),
        data: (listing) => _Page(listing: listing, focusQuestions: focusQuestions),
      ),
    );
  }
}

IconData _specIcon(String code) => switch (code) {
      'bedrooms' => Icons.bed_outlined,
      'bathrooms' => Icons.bathtub_outlined,
      'beds' => Icons.single_bed_outlined,
      'max_guests' => Icons.group_outlined,
      'area_sqft' || 'land_area' => Icons.square_foot_rounded,
      'floor' => Icons.stairs_outlined,
      'road_width_ft' => Icons.add_road_outlined,
      'facing' => Icons.explore_outlined,
      'room_type' => Icons.meeting_room_outlined,
      _ => Icons.info_outline,
    };

class _Page extends ConsumerWidget {
  const _Page({required this.listing, this.focusQuestions = false});
  final ListingDetail listing;
  final bool focusQuestions;

  void _reserve(BuildContext context, WidgetRef ref) {
    if (!listing.isBookable) return;
    final auth = ref.read(authControllerProvider);
    if (isListingOwner(listing, auth.user?.email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'This is your listing \u2014 you can\u2019t book it. Use Edit to update it.')),
      );
      return;
    }
    if (auth.status != AuthStatus.authenticated) {
      context.push(AppRoutes.loginWith(AppRoutes.listing(listing.id)));
      return;
    }
    context.push(AppRoutes.checkout(listing.id));
  }

  Future<void> _askInquiry(BuildContext context, WidgetRef ref) async {
    final auth = ref.read(authControllerProvider);
    if (isListingOwner(listing, auth.user?.email)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This is your listing.')));
      return;
    }
    if (auth.status != AuthStatus.authenticated) {
      context.push(AppRoutes.loginWith(AppRoutes.listing(listing.id)));
      return;
    }
    final message = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Ask about this place', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('Send a message or visit request. The host can accept to share exact location.', style: Theme.of(ctx).textTheme.bodySmall),
          const SizedBox(height: 12),
          TextField(controller: message, maxLines: 4, decoration: const InputDecoration(hintText: 'Message (optional)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send inquiry'))),
        ]),
      ),
    );
    if (sent != true || !context.mounted) return;
    final res = await ref.read(createInquiryProvider)(InquiryCreateParams(listingId: listing.id, message: message.text.trim().isEmpty ? null : message.text.trim()));
    if (!context.mounted) return;
    res.fold(
      (f) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.displayMessage))),
      (_) {
        refreshInquiries(ref);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inquiry sent.')));
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final l = listing;
    final authed = ref.watch(authControllerProvider.select((s) => s.status)) ==
        AuthStatus.authenticated;
    final myEmail =
        ref.watch(authControllerProvider.select((s) => s.user?.email));
    final isOwner = isListingOwner(l, myEmail);
    final saved = ref.watch(savedListingsProvider).contains(l.id);
    final hasRating = l.averageRating != null && l.reviewCount > 0;

    final facts = <(IconData, String, String)>[
      ...l.specifications.where((s) => s.highlight || s.numberValue != null || s.displayValue != null).take(6).map((s) => (
            _specIcon(s.code),
            s.displayValue ?? '${s.value ?? ''}',
            s.name,
          )),
      if (l.specifications.isEmpty && l.bedrooms != null)
        (Icons.bed_outlined, '${l.bedrooms}', l.bedrooms == 1 ? 'Bedroom' : 'Bedrooms'),
      if (l.specifications.isEmpty && l.bathrooms != null)
        (Icons.bathtub_outlined, _trim(l.bathrooms!), 'Bath'),
      if (l.specifications.isEmpty && l.maxGuests != null)
        (Icons.group_outlined, '${l.maxGuests}', l.maxGuests == 1 ? 'Guest' : 'Guests'),
      if (l.specifications.isEmpty && l.areaSqFt != null)
        (Icons.square_foot_rounded, formatNumber(l.areaSqFt!), 'sq ft'),
    ];

    Widget circle(IconData icon, VoidCallback onTap,
            {Color? color, String? tip}) =>
        Padding(
          padding: const EdgeInsets.all(6),
          child: Material(
            color: Colors.black45,
            shape: const CircleBorder(),
            child: SizedBox(
              width: 44,
              height: 44,
              child: IconButton(
                tooltip: tip,
                icon: Icon(icon, color: color ?? Colors.white, size: 22),
                onPressed: onTap,
              ),
            ),
          ),
        );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.explore);
        }
      },
      child: Column(children: [
      Expanded(
        child: CustomScrollView(slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            automaticallyImplyLeading: false,
            leadingWidth: 64,
            backgroundColor: p.canvas,
            surfaceTintColor: Colors.transparent,
            leading: circle(Icons.arrow_back_rounded, () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.explore);
              }
            }, tip: 'Back'),
            actions: [
              if (!isOwner)
                circle(
                  Icons.flag_outlined,
                  () {
                    if (!authed) {
                      context
                          .push(AppRoutes.loginWith(AppRoutes.listing(l.id)));
                      return;
                    }
                    _ReportListingSheet.show(context, ref, l);
                  },
                  color: Colors.white,
                  tip: 'Report listing',
                ),
              if (!isOwner)
                circle(
                  saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  () async {
                    if (!authed) {
                      context
                          .push(AppRoutes.loginWith(AppRoutes.listing(l.id)));
                      return;
                    }
                    final failure = await ref
                        .read(savedListingsProvider.notifier)
                        .toggle(l.id);
                    if (failure != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(failure.displayMessage)),
                      );
                    }
                  },
                  color: Colors.white,
                  tip: saved ? 'Remove from saved' : 'Save',
                ),
              if (!isOwner) const SizedBox(width: 6),
            ],
            flexibleSpace: FlexibleSpaceBar(
                background:
                    _Gallery(images: l.images, coverUrl: l.coverImageUrl)),
            // The rounded sheet top that overlaps the photo
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(24),
              child: Container(
                height: 24,
                decoration: BoxDecoration(
                  color: p.canvas,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      if (isOwner) const AppTag('Your listing'),
                      if (l.verified)
                        const AppTag('Verified host', verifiedHost: true),
                      if (l.negotiable)
                        const AppTag('Negotiable', verified: true),
                      AppTag(l.typeLabel),
                      AppTag(l.isForSale ? 'For sale' : 'For rent'),
                      if (l.bookingMode != null) AppTag(l.bookingMode!.label),
                    ]),
                    const SizedBox(height: 12),
                    Text(l.title, style: t.headlineLarge),
                    if (l.tagline != null && l.tagline!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(l.tagline!, style: t.bodyLarge),
                    ],
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: hasRating
                          ? () => context.push(AppRoutes.reviews(l.id))
                          : null,
                      borderRadius: BorderRadius.circular(6),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(Icons.place_outlined, size: 18, color: p.muted),
                          const SizedBox(width: 4),
                          Text(l.displayArea, style: t.bodyMedium),
                          if (hasRating) ...[
                            Text('  ·  ',
                                style: t.bodyMedium?.copyWith(color: p.muted)),
                            Icon(Icons.star_rounded, size: 16, color: p.star),
                            const SizedBox(width: 4),
                            Text(
                              l.averageRating!.toStringAsFixed(1),
                              style: t.titleSmall,
                            ),
                            Text(
                              ' (${l.reviewCount} ${l.reviewCount == 1 ? 'review' : 'reviews'})',
                              style: t.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isOwner && !l.active) ...[
                      const SizedBox(height: 14),
                      const ErrorBanner(
                          'This listing is paused. It is hidden from search until you activate it.'),
                    ],
                    if (!l.isBookable && !(isOwner && !l.active)) ...[
                      const SizedBox(height: 14),
                      ErrorBanner(
                        l.status == ListingStatus.rented
                            ? 'This place has already been rented.'
                            : 'This place is not available for booking right now.',
                      ),
                    ],
                    if (facts.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          for (var i = 0; i < facts.take(4).length; i++) ...[
                            Expanded(
                              child: _FactCard(
                                icon: facts[i].$1,
                                value: facts[i].$2,
                                label: facts[i].$3,
                              ),
                            ),
                            if (i != facts.take(4).length - 1)
                              const SizedBox(width: 10),
                          ],
                        ],
                      ),
                    ],
                    const _Divider(),
                    if (l.host != null) ...[
                      _HostCard(host: l.host!),
                      const _Divider(),
                    ],
                    Text('About this place', style: t.titleLarge),
                    const SizedBox(height: 8),
                    _ExpandableText(text: l.description),
                    const _Divider(),
                    Text('Good to know', style: t.titleLarge),
                    const SizedBox(height: 8),
                    _InfoRow(
                        icon: Icons.meeting_room_outlined,
                        label: 'Space',
                        value: l.roomType.label),
                    if (l.deposit != null && l.deposit! > 0)
                      _InfoRow(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Deposit',
                          value: formatRs(l.deposit!)),
                    if (l.availableFrom != null)
                      _InfoRow(
                          icon: Icons.event_available_outlined,
                          label: 'Available from',
                          value: formatDate(l.availableFrom!)),
                    if (l.minStayMonths != null)
                      _InfoRow(
                          icon: Icons.schedule_rounded,
                          label: 'Minimum stay',
                          value: l.minStayMonths == 0
                              ? 'No minimum stay'
                              : '${l.minStayMonths} ${l.minStayMonths == 1 ? 'month' : 'months'}'),
                    if (l.amenities.isNotEmpty) ...[
                      const _Divider(),
                      Text('What this place offers', style: t.titleLarge),
                      const SizedBox(height: 14),
                      _Amenities(amenities: l.amenities),
                    ],
                    const _Divider(),
                    ListingQuestionsSection(listing: l, focusWhenReady: focusQuestions),
                    const _Divider(),
                    Text('Where you\u2019ll be', style: t.titleLarge),
                    const SizedBox(height: 4),
                    Text(l.displayArea, style: t.bodyMedium),
                    const SizedBox(height: 12),
                    if (l.hasLocation)
                      ApproxLocationCard(
                          listingId: l.id,
                          latitude: l.latitude,
                          longitude: l.longitude)
                    else
                      const _NoMapCard(),
                    const _Divider(),
                    _ReviewsSection(listing: l),
                    if (l.houseRules.isNotEmpty) ...[
                      const _Divider(),
                      Text('House rules', style: t.titleLarge),
                      const SizedBox(height: 10),
                      for (final r in l.houseRules)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.check_rounded,
                                    size: 18, color: p.muted),
                                const SizedBox(width: 10),
                                Expanded(child: Text(r, style: t.bodyLarge)),
                              ]),
                        ),
                    ],
                  ]),
            ),
          ),
          SliverToBoxAdapter(
            child: _RecommendedListingsSection(listing: l),
          ),
        ]),
      ),
      Container(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(top: BorderSide(color: p.line)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 10, offset: Offset(0, -2))
          ],
        ),
        child: SafeArea(
          top: false,
          child: isOwner
              ? _OwnerBar(listing: l)
              : () {
                  final activeBooking = authed
                      ? ref.watch(myBookingsProvider).items.where((b) =>
                          b.listingId == l.id &&
                          const {
                            BookingStatus.requested,
                            BookingStatus.accepted,
                            BookingStatus.paid,
                            BookingStatus.pending,
                            BookingStatus.confirmed,
                            BookingStatus.checkedIn,
                          }.contains(b.status)).firstOrNull
                      : null;
                  final unavailableNote = l.status == ListingStatus.rented
                      ? 'This place has already been rented.'
                      : 'This place is not available for booking right now.';
                  final note = activeBooking != null
                      ? (activeBooking.status == BookingStatus.requested
                          ? 'You already have a request for this listing.'
                          : 'You already have an active booking for this listing.')
                      : !l.isBookable
                          ? unavailableNote
                          : (l.bookingMode == BookingMode.inquiry
                              ? 'Send an inquiry or visit request. Exact location is shared after the host accepts.'
                              : l.bookingMode == BookingMode.direct
                                  ? 'Direct booking: contact shared instantly. Call host to confirm${l.negotiable ? ' or negotiate price.' : '.'}'
                                  : 'Contact details are shared after booking${l.negotiable ? ' (price negotiable).' : '.'}');

                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(formatRs(l.rent), style: t.titleLarge),
                                  Text(l.pricingType.unit, style: t.bodySmall),
                                ]),
                          ),
                          const SizedBox(width: 20),
                          if (activeBooking != null)
                            Expanded(
                              child: AppButton(
                                label: activeBooking.status == BookingStatus.requested
                                    ? 'View request'
                                    : 'View booking',
                                onPressed: () =>
                                    context.push(AppRoutes.booking(activeBooking.id)),
                              ),
                            )
                          else if (l.isBookable)
                            Expanded(
                              child: AppButton(
                                label: l.bookingMode == BookingMode.inquiry
                                    ? 'Ask / visit'
                                    : l.bookingMode == BookingMode.direct
                                        ? 'Book now'
                                        : 'Request to book',
                                onPressed: () => l.bookingMode == BookingMode.inquiry
                                    ? _askInquiry(context, ref)
                                    : _reserve(context, ref),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: p.surfaceAlt,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.line),
                              ),
                              child: Text(
                                l.status == ListingStatus.rented
                                    ? 'Rented'
                                    : 'Not available',
                                style: t.labelMedium?.copyWith(color: p.muted),
                              ),
                            ),
                        ]),
                        const SizedBox(height: 8),
                        Text(
                          note,
                          style: t.bodySmall?.copyWith(color: p.muted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }(),
        ),
      ),
    ]),
  );
}

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

/// Bottom bar shown to the host instead of "Reserve": edit, pause/activate, delete.
class _OwnerBar extends ConsumerStatefulWidget {
  const _OwnerBar({required this.listing});
  final ListingDetail listing;

  @override
  ConsumerState<_OwnerBar> createState() => _OwnerBarState();
}

class _OwnerBarState extends ConsumerState<_OwnerBar> {
  bool _busy = false;

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _edit() => context.push(AppRoutes.listingEdit(widget.listing.id));

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() => _busy = true);
    final result =
        await ref.read(toggleListingActiveProvider)(widget.listing.id);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Success(:final data):
        ref.invalidate(listingDetailProvider(widget.listing.id));
        ref.invalidate(myListingsProvider);
        _snack(data.active
            ? 'Listing activated. It is visible in search again.'
            : 'Listing paused. It is hidden from search.');
      case Err(:final failure):
        _snack(failure.displayMessage);
    }
  }

  Future<void> _toggleAvailable() async {
    if (_busy) return;
    setState(() => _busy = true);
    final next = !widget.listing.available;
    final result = await ref.read(updateListingProvider)(
      widget.listing.id,
      ListingUpdateParams(available: next),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Success(:final data):
        ref.invalidate(listingDetailProvider(widget.listing.id));
        ref.invalidate(myListingsProvider);
        _snack(data.available
            ? 'Listing marked as available.'
            : 'Listing marked as unavailable. Still visible in search, but booking is disabled.');
      case Err(:final failure):
        _snack(failure.displayMessage);
    }
  }

  Future<void> _delete() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete listing?'),
        content: const Text(
            'This removes the listing from HamroSpace. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final result = await ref.read(deleteListingProvider)(widget.listing.id);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Success():
        ref.invalidate(myListingsProvider);
        _snack('Listing deleted.');
        context.pop();
      case Err(:final failure):
        _snack(failure.displayMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final l = widget.listing;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
      child: Row(children: [
        Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(formatRs(l.rent), style: t.titleLarge),
              Text(
                l.active
                    ? (l.available
                        ? 'Your listing \u00b7 Live'
                        : 'Your listing \u00b7 Unavailable')
                    : 'Your listing \u00b7 Paused',
                style: t.bodySmall?.copyWith(
                    color: (l.active && l.available) ? p.muted : p.error),
              ),
            ]),
        const SizedBox(width: 20),
        Expanded(
          child: AppButton(
            label: 'Edit listing',
            onPressed: _busy ? null : _edit,
          ),
        ),
        const SizedBox(width: 2),
        PopupMenuButton<String>(
          enabled: !_busy,
          tooltip: 'Listing actions',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) {
            switch (value) {
              case 'toggle_available':
                _toggleAvailable();
              case 'toggle':
                _toggle();
              case 'delete':
                _delete();
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'toggle_available',
              child: Text(l.available ? 'Mark unavailable' : 'Mark available'),
            ),
            PopupMenuItem(
              value: 'toggle',
              child: Text(l.active ? 'Pause listing' : 'Activate listing'),
            ),
            const PopupMenuItem(value: 'delete', child: Text('Delete listing')),
          ],
        ),
      ]),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Divider(height: 1, color: context.palette.line),
      );
}

class _FactCard extends StatelessWidget {
  const _FactCard(
      {required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: p.muted),
          const SizedBox(height: 10),
          Text(value, style: t.titleMedium),
          const SizedBox(height: 2),
          Text(
            label,
            style: t.bodySmall?.copyWith(fontSize: 11, color: p.muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(
      {required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(icon, size: 20, color: p.muted),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: t.bodyLarge)),
        Text(value,
            style: t.bodyLarge
                ?.copyWith(color: p.ink, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _HostCard extends StatelessWidget {
  const _HostCard({required this.host});
  final ListingHost host;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final name = (host.fullName != null && host.fullName!.trim().isNotEmpty)
        ? host.fullName!.trim()
        : 'Host';
    final fallback = Container(
      color: p.primarySoft,
      alignment: Alignment.center,
      child: Text(name[0].toUpperCase(),
          style: t.titleMedium?.copyWith(
              color: p.primarySoftText, fontWeight: FontWeight.w800)),
    );
    return Row(children: [
      ClipOval(
        child: SizedBox(
          width: 52,
          height: 52,
          child: (host.profileImageUrl == null || host.profileImageUrl!.isEmpty)
              ? fallback
              : CachedNetworkImage(
                  imageUrl: resolveMediaUrl(host.profileImageUrl!),
                  fit: BoxFit.cover,
                  placeholder: (_, __) => fallback,
                  errorWidget: (_, __, ___) => fallback,
                ),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Hosted by $name', style: t.titleMedium),
          Text('Responds to booking requests', style: t.bodySmall),
        ]),
      ),
    ]);
  }
}

class _ExpandableText extends StatefulWidget {
  const _ExpandableText({required this.text});
  final String text;

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final long = widget.text.length > 180;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: Text(widget.text,
            style: t.bodyLarge,
            maxLines: _open || !long ? null : 4,
            overflow: TextOverflow.fade),
      ),
      if (long)
        TextButton(
          style: TextButton.styleFrom(
              padding: EdgeInsets.zero, minimumSize: const Size(0, 36)),
          onPressed: () => setState(() => _open = !_open),
          child: Text(_open ? 'Show less' : 'Read more'),
        ),
    ]);
  }
}

class _Amenities extends StatelessWidget {
  const _Amenities({required this.amenities});
  final List<Amenity> amenities;

  Widget _item(BuildContext context, Amenity a) {
    final p = context.palette;
    return Row(children: [
      Icon(amenityIcon(a.name, a.iconUrl), size: 20, color: p.muted),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          a.name,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: p.ink),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    const preview = 8;
    final shown = amenities.take(preview).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: shown.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 12,
          mainAxisExtent: 24,
        ),
        itemBuilder: (context, i) => _item(context, shown[i]),
      ),
      if (amenities.length > preview) ...[
        const SizedBox(height: 12),
        AppButton(
          label: 'Show all',
          variant: AppButtonVariant.secondary,
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            showDragHandle: true,
            builder: (ctx) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                Text('What this place offers',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                for (final a in amenities)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _item(ctx, a),
                  ),
              ],
            ),
          ),
        ),
      ],
    ]);
  }
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.images, this.coverUrl});
  final List<ListingImage> images;

  /// Used when the gallery list is empty but the listing still has a cover.
  final String? coverUrl;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _index = 0;

  List<String> get _urls {
    if (widget.images.isNotEmpty) {
      return widget.images
          .map((image) => image.imageUrl)
          .toList(growable: false);
    }
    final cover = widget.coverUrl;
    return cover == null || cover.isEmpty ? const [] : [cover];
  }

  void _openViewer(List<String> urls) {
    final current = _index.clamp(0, urls.length - 1).toInt();
    ListingPhotoViewerScreen.show(
      context,
      imageUrls: urls,
      initialIndex: current,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final placeholder = Container(
      color: p.placeholder,
      alignment: Alignment.center,
      child: Icon(Icons.home_work_outlined, size: 56, color: p.muted),
    );
    final urls = _urls;
    if (urls.isEmpty) return placeholder;
    final current = _index.clamp(0, urls.length - 1).toInt();

    return Stack(fit: StackFit.expand, children: [
      Semantics(
        button: true,
        label: 'Open photo viewer',
        child: GestureDetector(
          onTap: () => _openViewer(urls),
          child: PageView.builder(
            itemCount: urls.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => CachedNetworkImage(
              imageUrl: resolveMediaUrl(urls[i]),
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: p.placeholder),
              errorWidget: (_, __, ___) => placeholder,
            ),
          ),
        ),
      ),
      // soft top scrim so the back / save buttons stay readable
      IgnorePointer(
        child: Container(
          height: 110,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x66000000), Color(0x00000000)],
            ),
          ),
        ),
      ),
      if (urls.isNotEmpty)
        Positioned(
          right: 14,
          bottom: 36,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${current + 1} / ${urls.length}',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontSize: 12, color: Colors.white),
            ),
          ),
        ),
    ]);
  }
}

class _ReviewsSection extends ConsumerWidget {
  const _ReviewsSection({required this.listing});
  final ListingDetail listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final async = ref.watch(listingReviewsProvider(listing.id));
    final avg = listing.averageRating;
    final auth = ref.watch(authControllerProvider);
    final checkedInBooking = auth.status == AuthStatus.authenticated
        ? ref
            .watch(myBookingsProvider)
            .items
            .where((b) =>
                b.listingId == listing.id &&
                (b.status == BookingStatus.checkedIn ||
                    b.status == BookingStatus.completed))
            .firstOrNull
        : null;
    final canWriteReview = checkedInBooking != null &&
        (ref.watch(bookingDetailProvider(checkedInBooking.id)).valueOrNull
                ?.canReview ??
            true);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Reviews', style: t.titleLarge),
        const Spacer(),
        if (avg != null && listing.reviewCount > 0) ...[
          Icon(Icons.star_rounded, size: 20, color: context.palette.star),
          const SizedBox(width: 4),
          Text('${avg.toStringAsFixed(1)} (${listing.reviewCount})',
              style: t.titleSmall),
        ],
      ]),
      const SizedBox(height: 12),
      async.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, __) => Row(children: [
          Expanded(child: Text('Could not load reviews.', style: t.bodyMedium)),
          TextButton(
              onPressed: () =>
                  ref.invalidate(listingReviewsProvider(listing.id)),
              child: const Text('Retry')),
        ]),
        data: (reviews) {
          final writeButton = canWriteReview
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: AppButton(
                    label: 'Leave a review',
                    icon: Icons.rate_review_outlined,
                    variant: AppButtonVariant.secondary,
                    onPressed: () async {
                      final submitted = await ReviewSheet.show(
                        context,
                        bookingId: checkedInBooking.id,
                        listingId: listing.id,
                        listingTitle: listing.title,
                      );
                      if (submitted == true) {
                        ref.invalidate(listingReviewsProvider(listing.id));
                        ref.invalidate(listingDetailProvider(listing.id));
                        ref.invalidate(bookingDetailProvider(checkedInBooking.id));
                      }
                    },
                  ),
                )
              : null;

          if (reviews.isEmpty) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No reviews yet. Guests can review once checked in.',
                  style: t.bodyMedium,
                ),
                if (writeButton != null) writeButton,
              ],
            );
          }
          final preview = reviews.take(3).toList();
          return Column(children: [
            for (final r in preview)
              Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ReviewCard(review: r)),
            AppButton(
              label: 'See all reviews',
              variant: AppButtonVariant.secondary,
              onPressed: () => context.push(AppRoutes.reviews(listing.id)),
            ),
            if (writeButton != null) writeButton,
          ]);
        },
      ),
    ]);
  }
}

/// Shown instead of a map when the listing has no usable coordinates (they would land in the ocean).
class _NoMapCard extends StatelessWidget {
  const _NoMapCard();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Row(children: [
        Icon(Icons.map_outlined, color: p.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
              'Map not available for this place yet. The host has not pinned the location.',
              style: Theme.of(context).textTheme.bodyMedium),
        ),
      ]),
    );
  }
}

class _ReportListingSheet {
  static const _reasons = <(String code, String label)>[
    ('LISTING_MISMATCH', 'Listing doesn\u2019t match photos or details'),
    ('UNFRIENDLY_BEHAVIOUR', 'Unfriendly or rude behaviour'),
    ('MISLEADING_PRICE', 'Misleading price or hidden fees'),
    ('FAKE_OR_SCAM', 'Fake listing or scam'),
    ('UNAVAILABLE_OR_RENTED', 'Already rented / unavailable'),
    ('INAPPROPRIATE_CONTENT', 'Inappropriate content'),
    ('OTHER', 'Other'),
  ];

  static Future<void> show(
    BuildContext context,
    WidgetRef ref,
    ListingDetail listing,
  ) {
    return ReportSheet.show(
      context,
      title: 'Report listing',
      subtitle: listing.title,
      topics: _reasons,
      successMessage:
          'Report submitted. Thank you for keeping HamroSpace safe.',
      onSubmit: (reason, message) => guard(
        () => ListingRemoteDataSource(
          ref.read(apiClientProvider),
          ref.read(presignedUploaderProvider),
        ).reportListing(listing.id, reason: reason, message: message),
      ),
    );
  }
}

typedef _RecommendedKey = ({
  String id,
  double? lat,
  double? lng,
  PropertyType propertyType,
});

final _recommendedForListingProvider = FutureProvider.autoDispose
    .family<List<ListingSummary>, _RecommendedKey>((ref, args) async {
  final getRecs = ref.watch(getHomeRecommendationsProvider);
  final hasLoc = args.lat != null &&
      args.lng != null &&
      (args.lat != 0 || args.lng != 0);

  if (hasLoc) {
    final nearby = await getRecs(
      mode: RecommendationMode.nearest,
      filter: ListingFilter(latitude: args.lat, longitude: args.lng),
      page: const PageRequest(page: 0, size: 12),
    );
    final items = nearby.fold(
      (_) => const <ListingSummary>[],
      (p) => p.items.where((e) => e.id != args.id).toList(),
    );
    if (items.isNotEmpty) return items;
  }

  final similar = await getRecs(
    mode: RecommendationMode.bestMatch,
    filter: ListingFilter(propertyType: args.propertyType),
    page: const PageRequest(page: 0, size: 12),
  );
  final similarItems = similar.fold(
    (_) => const <ListingSummary>[],
    (p) => p.items.where((e) => e.id != args.id).toList(),
  );
  if (similarItems.isNotEmpty) return similarItems;

  final fallback = await getRecs(
    mode: RecommendationMode.bestMatch,
    page: const PageRequest(page: 0, size: 12),
  );
  return fallback.fold(
    (_) => const <ListingSummary>[],
    (p) => p.items.where((e) => e.id != args.id).toList(),
  );
});

class _RecommendedListingsSection extends ConsumerWidget {
  const _RecommendedListingsSection({required this.listing});
  final ListingDetail listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_recommendedForListingProvider((
      id: listing.id,
      lat: listing.hasLocation ? listing.latitude : null,
      lng: listing.hasLocation ? listing.longitude : null,
      propertyType: listing.propertyType,
    )));

    return async.when(
      loading: () => Padding(
        padding: const EdgeInsets.only(bottom: 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: _Divider(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                listing.hasLocation
                    ? 'Nearby & recommended'
                    : 'Recommended places',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            SizedBox(
              height: 270,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      width: 290,
                      margin: const EdgeInsets.only(right: 14),
                      decoration: BoxDecoration(
                        color: context.palette.placeholder,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        final t = Theme.of(context).textTheme;
        final p = context.palette;
        return Padding(
          padding: const EdgeInsets.only(bottom: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: _Divider(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        listing.hasLocation
                            ? 'Nearby & recommended'
                            : 'Recommended places',
                        style: t.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.search),
                      child: const Text('Explore all'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Text(
                  listing.hasLocation
                      ? 'Other places around ${listing.displayArea}'
                      : 'Similar ${listing.typeLabel.toLowerCase()}s you might like',
                  style: t.bodySmall?.copyWith(color: p.muted),
                ),
              ),
              SizedBox(
                height: 270,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) => NearbyCard(
                    listing: items[i],
                    onTap: () => context.push(AppRoutes.listing(items[i].id)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
