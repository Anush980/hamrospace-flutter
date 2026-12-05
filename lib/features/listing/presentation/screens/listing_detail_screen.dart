import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/widgets/app_button.dart';
import 'package:hamrospace/core/widgets/rating_stars.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/screens/listing_photo_viewer_screen.dart';
import 'package:hamrospace/features/listing/presentation/util/listing_owner.dart';
import 'package:hamrospace/features/listing/presentation/widgets/amenity_icons.dart';
import 'package:hamrospace/features/listing/presentation/widgets/location_card.dart';
import 'package:hamrospace/features/review/presentation/providers/review_providers.dart';
import 'package:hamrospace/features/review/presentation/widgets/review_card.dart';
import 'package:hamrospace/features/saved/presentation/providers/saved_providers.dart';

/// Public listing page. Guests see the area only; the exact address unlocks after a booking is
/// accepted. "Reserve" opens the checkout (details, then payment).
class ListingDetailScreen extends ConsumerWidget {
  const ListingDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(listingDetailProvider(id));
    return Scaffold(
      body: async.when(
        loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
        error: (e, _) => Scaffold(
          appBar: AppBar(),
          body: ErrorView(
            failure: e is Failure
                ? e
                : const Failure(
                    type: FailureType.unknown,
                    message: 'Could not load this place.'),
            onRetry: () => ref.invalidate(listingDetailProvider(id)),
          ),
        ),
        data: (listing) => _Page(listing: listing),
      ),
    );
  }
}

class _Page extends ConsumerWidget {
  const _Page({required this.listing});
  final ListingDetail listing;

  void _reserve(BuildContext context, WidgetRef ref) {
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
      if (l.bedrooms != null)
        (
          Icons.bed_outlined,
          '${l.bedrooms}',
          l.bedrooms == 1 ? 'Bedroom' : 'Bedrooms'
        ),
      if (l.bathrooms != null)
        (Icons.bathtub_outlined, _trim(l.bathrooms!), 'Bath'),
      if (l.maxGuests != null)
        (Icons.group_outlined, '${l.maxGuests}', 'Guests'),
      if (l.areaSqFt != null)
        (Icons.square_foot_rounded, formatNumber(l.areaSqFt!), 'sq ft'),
      if (l.beds != null)
        (Icons.single_bed_outlined, '${l.beds}', l.beds == 1 ? 'Bed' : 'Beds'),
    ];

    Widget circle(IconData icon, VoidCallback onTap,
            {Color? color, String? tip}) =>
        Padding(
          padding: const EdgeInsets.all(6),
          child: Material(
            color: p.surface,
            elevation: 2,
            shape: const CircleBorder(),
            child: IconButton(
                tooltip: tip,
                icon: Icon(icon, color: color ?? p.ink, size: 22),
                onPressed: onTap),
          ),
        );

    return Column(children: [
      Expanded(
        child: CustomScrollView(slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 320,
            automaticallyImplyLeading: false,
            leadingWidth: 64,
            backgroundColor: p.canvas,
            surfaceTintColor: Colors.transparent,
            leading: circle(Icons.arrow_back_rounded, () => context.pop(),
                tip: 'Back'),
            actions: [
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
                  color: saved ? p.ink : null,
                  tip: saved ? 'Remove from saved' : 'Save',
                ),
              if (!isOwner) const SizedBox(width: 6),
            ],
            flexibleSpace: FlexibleSpaceBar(
                background:
                    _Gallery(images: l.images, coverUrl: l.coverImageUrl)),
            // The rounded sheet top that overlaps the photo
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(22),
              child: Container(
                height: 22,
                decoration: BoxDecoration(
                  color: p.canvas,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(26)),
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
                        const AppTag('Verified host', verified: true),
                      AppTag(l.propertyType.label),
                      AppTag(l.roomType.label),
                    ]),
                    const SizedBox(height: 12),
                    Text(l.title, style: t.headlineLarge),
                    if (l.tagline != null && l.tagline!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(l.tagline!, style: t.bodyLarge),
                    ],
                    const SizedBox(height: 12),
                    Row(children: [
                      Icon(Icons.place_outlined, size: 18, color: p.muted),
                      const SizedBox(width: 4),
                      Expanded(child: Text(l.displayArea, style: t.bodyMedium)),
                    ]),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: hasRating
                          ? () => context.push(AppRoutes.reviews(l.id))
                          : null,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (hasRating) ...[
                          RatingStars(rating: l.averageRating!, size: 16),
                          const SizedBox(width: 6),
                          Text(l.averageRating!.toStringAsFixed(1),
                              style: t.titleSmall),
                          Text(
                              '  \u00b7  ${l.reviewCount} review${l.reviewCount == 1 ? '' : 's'}',
                              style: t.bodyMedium?.copyWith(
                                  decoration: TextDecoration.underline)),
                        ] else
                          Text('No reviews yet', style: t.bodyMedium),
                      ]),
                    ),
                    if (isOwner && !l.active) ...[
                      const SizedBox(height: 14),
                      const ErrorBanner(
                          'This listing is paused. It is hidden from search until you activate it.'),
                    ],
                    if (!l.available) ...[
                      const SizedBox(height: 14),
                      const ErrorBanner(
                          'This place is not available right now.'),
                    ],
                    if (facts.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 84,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: facts.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                          itemBuilder: (_, i) => _FactCard(
                              icon: facts[i].$1,
                              value: facts[i].$2,
                              label: facts[i].$3),
                        ),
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
                          value: '${l.minStayMonths} months'),
                    if (l.amenities.isNotEmpty) ...[
                      const _Divider(),
                      Text('What this place offers', style: t.titleLarge),
                      const SizedBox(height: 14),
                      _Amenities(amenities: l.amenities),
                    ],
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
              : Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(children: [
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(formatRs(l.rent), style: t.titleLarge),
                          Text(l.pricingType.unit, style: t.bodySmall),
                        ]),
                    const SizedBox(width: 20),
                    Expanded(
                      child: AppButton(
                        label: !l.available
                            ? 'Not available'
                            : (authed ? 'Reserve' : 'Log in to reserve'),
                        onPressed:
                            l.available ? () => _reserve(context, ref) : null,
                      ),
                    ),
                  ]),
                ),
        ),
      ),
    ]);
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
                    ? 'Your listing \u00b7 Live'
                    : 'Your listing \u00b7 Paused',
                style:
                    t.bodySmall?.copyWith(color: l.active ? p.muted : p.error),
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
              case 'toggle':
                _toggle();
              case 'delete':
                _delete();
            }
          },
          itemBuilder: (_) => [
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
      width: 92,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 22, color: p.accent),
            Text.rich(
                TextSpan(children: [
                  TextSpan(text: value, style: t.titleSmall),
                  TextSpan(text: ' $label', style: t.bodySmall),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ]),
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
      Icon(amenityIcon(a.name, a.iconUrl), size: 22, color: p.ink),
      const SizedBox(width: 12),
      Expanded(
          child: Text(a.name,
              style: Theme.of(context).textTheme.bodyLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    const preview = 6;
    final shown = amenities.take(preview).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final a in shown)
        Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _item(context, a)),
      if (amenities.length > preview)
        AppButton(
          label: 'Show all ${amenities.length} amenities',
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
                      child: _item(ctx, a)),
              ],
            ),
          ),
        ),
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
      if (urls.length > 1)
        Positioned(
          right: 14,
          bottom: 36,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: p.ink.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${current + 1} / ${urls.length}',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontSize: 12, color: p.canvas),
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
          if (reviews.isEmpty) {
            return Text('No reviews yet. Guests can review after their stay.',
                style: t.bodyMedium);
          }
          return Column(children: [
            for (final r in reviews.take(3))
              Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ReviewCard(review: r)),
            if (reviews.length > 3)
              AppButton(
                label: 'See all ${reviews.length} reviews',
                variant: AppButtonVariant.secondary,
                onPressed: () => context.push(AppRoutes.reviews(listing.id)),
              ),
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
