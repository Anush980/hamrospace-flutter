import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/end_of_list_footer.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/home/presentation/providers/home_providers.dart';
import 'package:hamrospace/features/home/presentation/widgets/nearby_card.dart';
import 'package:hamrospace/features/home_service/presentation/providers/home_service_providers.dart';
// If this path is wrong, let your IDE fix it: it must point to the file that contains HomeServicesScreen.
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/widgets/listing_card.dart';
import 'package:hamrospace/features/search/presentation/providers/search_providers.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/features/notification/presentation/providers/notification_providers.dart';

/// Home: greeting + location, search, promo banners, rent services,
/// home services, recommended and nearest feeds.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _nearestKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final authed =
          ref.read(authControllerProvider).status == AuthStatus.authenticated;
      if (authed) {
        ref.read(notificationPermissionServiceProvider).requestIfNeeded();
      }
    });
  }

  Future<void> _refresh() => refreshHome(ref);

  void _scrollToNearest() {
    final ctx = _nearestKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  /// Opens the same screen as the "More" tile (all home services).
  void _openAllServices() => _openService();

  /// Opens the Home Services list from Profile section, pre-filtered to [name] when that category exists.
  Future<void> _openService([String? name]) async {
    String? id;
    String? label;
    if (name != null) {
      try {
        final cats = await ref.read(serviceCategoriesProvider.future);
        for (final c in cats) {
          if (c.name.toLowerCase() == name.toLowerCase()) {
            id = c.id;
            label = c.name;
            break;
          }
        }
      } catch (_) {
        // Fall back to the unfiltered list.
      }
    }
    if (!mounted) return;
    final params = <String, String>{
      if (id != null) 'categoryId': id,
      if (label != null) 'categoryName': label,
    };
    final uri = Uri(
      path: AppRoutes.homeServices,
      queryParameters: params.isEmpty ? null : params,
    );
    context.push(uri.toString());
  }

  /// Opens the same flow as the + button in the bottom bar.
  void _openHostFlow() {
    final authed =
        ref.read(authControllerProvider).status == AuthStatus.authenticated;
    context.push(authed
        ? AppRoutes.newListing
        : AppRoutes.loginWith(AppRoutes.newListing));
  }

  @override
  Widget build(BuildContext context) {
    final scroll = ref.watch(homeScrollControllerProvider);
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final recommended = ref.watch(recommendedFeedProvider);
    final recommendedNotifier = ref.read(recommendedFeedProvider.notifier);
    final nearest = ref.watch(nearestFeedProvider);
    final nearestNotifier = ref.read(nearestFeedProvider.notifier);
    final nearestAtEnd = nearest.items.isNotEmpty &&
        !nearest.hasNext &&
        !nearest.loadingMore &&
        nearest.failure == null;
    final loc = ref.watch(homeLocationProvider);
    final user = ref.watch(authControllerProvider.select((s) => s.user));
    final authed = ref.watch(authControllerProvider.select((s) => s.status)) ==
        AuthStatus.authenticated;
    final unseen = authed ? ref.watch(notificationUnreadCountProvider) : 0;
    final bookingsState = authed ? ref.watch(myBookingsProvider) : null;
    dynamic nextBooking;
    if (bookingsState != null) {
      final candidates = bookingsState.items
          .where((b) =>
              b.status == BookingStatus.accepted ||
              b.status == BookingStatus.paid ||
              b.status == BookingStatus.confirmed ||
              b.status == BookingStatus.checkedIn)
          .toList()
        ..sort((a, b) => (a.moveInDate ?? DateTime(2100))
            .compareTo(b.moveInDate ?? DateTime(2100)));
      if (candidates.isNotEmpty) nextBooking = candidates.first;
    }

    final first = (user?.fullName ?? '').trim().split(RegExp(r'\s+')).first;
    final greeting = first.isEmpty ? 'Hello there!' : 'Hello $first!';
    final locationText = loc.label ??
        (loc.denied
            ? 'Choose your location'
            : (loc.loading ? 'Finding your location\u2026' : 'Your area'));

    Widget title(String text, {Widget? trailing, Key? key}) => Padding(
          key: key,
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 14),
          child: Row(children: [
            Expanded(
                child: Text(text,
                    style: t.headlineMedium?.copyWith(fontSize: 22))),
            if (trailing != null) trailing,
          ]),
        );
    Widget roundButton(IconData icon, String tip, VoidCallback onTap) =>
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Material(
            color: p.surfaceAlt,
            shape: const CircleBorder(),
            child: IconButton(
                tooltip: tip, icon: Icon(icon, color: p.ink), onPressed: onTap),
          ),
        );

    // Rent services: open Search pre-filtered by property type.
    void openRent(String type) {
      final propertyType = switch (type) {
        'room' => PropertyType.room,
        'flat' => PropertyType.flat,
        'apartment' => PropertyType.apartment,
        'housing' || 'house' => PropertyType.house,
        'shutter' => PropertyType.shutter,
        _ => null,
      };
      ref.read(searchFilterProvider.notifier).update(
            ListingFilter(propertyType: propertyType),
          );
      context.go(AppRoutes.search);
    }

    final banners = <PromoBanner>[
      PromoBanner(
        title: 'Need a pro at home?',
        subtitle: 'Electrician, plumber, mover & more',
        cta: 'Call & Book',
        icon: Icons.bolt_rounded,
        colors: const [Color(0xFFA82B3A), Color(0xFFC23B42)],
        onTap: _openAllServices,
      ),
      PromoBanner(
        title: 'Earn by hosting',
        subtitle: 'List your place on HamroSpace',
        cta: 'Start hosting',
        icon: Icons.add_home_work_outlined,
        colors: const [Color(0xFF1C1E26), Color(0xFF343848)],
        onTap: _openHostFlow,
      ),
      PromoBanner(
        title: 'Verified hosts',
        subtitle: 'Find rooms from verified hosts',
        cta: 'Browse rooms',
        icon: Icons.verified_outlined,
        colors: const [Color(0xFF2B3850), Color(0xFF44536E)],
        onTap: _scrollToNearest,
      ),
      PromoBanner(
        title: 'Offer your service',
        subtitle: 'Join as electrician, plumber, mover & more',
        cta: 'Get started',
        icon: Icons.handyman_outlined,
        colors: const [Color(0xFF1F6A5A), Color(0xFF2E8B78)],
        onTap: () {
          ref.read(editingHomeServiceProvider.notifier).state = null;
          context.push(AppRoutes.submitHomeService);
        },
      ),
    ];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.pixels >= n.metrics.maxScrollExtent - 500) {
              nearestNotifier.loadMore();
            }
            return false;
          },
          child: CustomScrollView(
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Header: greeting + location + notifications
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(greeting,
                                  style:
                                      t.headlineLarge?.copyWith(fontSize: 30)),
                              const SizedBox(height: 4),
                              InkWell(
                                onTap: () => context.go(AppRoutes.search),
                                child: Row(children: [
                                  Icon(Icons.location_on_outlined,
                                      size: 18, color: p.primary),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(locationText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.bodyMedium),
                                  ),
                                ]),
                              ),
                            ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Material(
                          color: p.surfaceAlt,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Notifications',
                            icon: Badge(
                              isLabelVisible: unseen > 0,
                              label: Text('$unseen'),
                              backgroundColor: p.primary,
                              child: Icon(Icons.notifications_none_rounded,
                                  color: p.ink),
                            ),
                            onPressed: () =>
                                context.push(AppRoutes.notifications),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),

              // Search bar (opens the same Search screen as the bottom bar)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.go(AppRoutes.search),
                    child: Container(
                      height: 54,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: p.surfaceAlt,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(children: [
                        Icon(Icons.search_rounded, color: p.muted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Search rooms, flats, areas\u2026',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodyLarge?.copyWith(color: p.muted)),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),

              if (recommended.loading || nearest.loading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                ),

              if (nextBooking != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () =>
                          context.push(AppRoutes.booking(nextBooking.id)),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            p.primarySoft.withValues(alpha: 0.7),
                            p.surface
                          ]),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.line),
                        ),
                        child: Row(children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(12)),
                            child: Icon(Icons.event_available_outlined,
                                color: p.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text('Upcoming booking',
                                    style: t.labelMedium?.copyWith(
                                        color: p.muted,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(nextBooking.listingTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text(
                                  nextBooking.moveInDate != null
                                      ? 'Move-in ${formatDate(nextBooking.moveInDate!)}'
                                      : 'Confirmed booking',
                                  style: t.bodySmall?.copyWith(
                                      color: p.primarySoftText,
                                      fontWeight: FontWeight.w600),
                                ),
                              ])),
                          Icon(Icons.chevron_right, color: p.muted),
                        ]),
                      ),
                    ),
                  ),
                ),

              // Promo banners
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: PromoBannerCarousel(banners: banners),
                ),
              ),

              // Rent services
              SliverToBoxAdapter(child: title('Rent')),
              SliverToBoxAdapter(
                child: _ServiceRow(items: [
                  _ServiceItem(
                      'Room', Icons.bed_outlined, () => openRent('room')),
                  _ServiceItem(
                      'Flat', Icons.apartment_outlined, () => openRent('flat')),
                  _ServiceItem('Apartment', Icons.domain_outlined,
                      () => openRent('apartment')),
                  _ServiceItem('Housing', Icons.home_outlined,
                      () => openRent('housing')),
                ]),
              ),

              // Home services
              SliverToBoxAdapter(
                child: title('Home services'),
              ),
              SliverToBoxAdapter(
                child: _ServiceRow(items: [
                  _ServiceItem('Electrician', Icons.bolt_rounded,
                      () => _openService('Electrician')),
                  _ServiceItem('Plumber', Icons.plumbing_outlined,
                      () => _openService('Plumber')),
                  _ServiceItem('Mover', Icons.local_shipping_outlined,
                      () => _openService('Mover')),
                  _ServiceItem(
                      'More', Icons.grid_view_rounded, _openAllServices),
                ]),
              ),

              // Recommended for you
              SliverToBoxAdapter(
                child: title(
                  'Recommended for you',
                  trailing: roundButton(Icons.chevron_right_rounded, 'See all',
                      () => context.go(AppRoutes.search)),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 270,
                  child: recommended.loading && recommended.items.isEmpty
                      ? ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          children: [
                            for (var i = 0; i < 3; i++)
                              const _CarouselSkeleton()
                          ],
                        )
                      : recommended.failure != null && recommended.items.isEmpty
                          ? Center(
                              child: TextButton(
                                onPressed: recommendedNotifier.refresh,
                                child: Text(
                                    '${recommended.failure!.displayMessage}. Tap to retry'),
                              ),
                            )
                          : recommended.items.isEmpty
                              ? Center(
                                  child: Text('No places yet',
                                      style: t.bodyMedium))
                              : ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  itemCount: recommended.items.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 14),
                                  itemBuilder: (_, i) => NearbyCard(
                                    listing: recommended.items[i],
                                    onTap: () => context.push(AppRoutes.listing(
                                        recommended.items[i].id)),
                                  ),
                                ),
                ),
              ),

              // Nearest to you
              SliverToBoxAdapter(
                child: title('Nearest to you', key: _nearestKey),
              ),
              if (loc.point == null && loc.loading)
                const SliverToBoxAdapter(
                    child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator())))
              else if (loc.point == null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.line),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.location_off_outlined, color: p.muted),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Turn on location to see places nearest to you.',
                                  style: t.bodyMedium?.copyWith(color: p.body),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    TextButton(
                                      onPressed: () => ref
                                          .read(homeLocationProvider.notifier)
                                          .load(),
                                      style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(0, 36),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap),
                                      child: const Text('Enable location'),
                                    ),
                                    const SizedBox(width: 12),
                                    TextButton(
                                      onPressed: () =>
                                          context.go(AppRoutes.search),
                                      style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(0, 36),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap),
                                      child: const Text('Search places'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (nearest.loading && nearest.items.isEmpty)
                const SliverToBoxAdapter(
                    child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator())))
              else if (nearest.failure != null && nearest.items.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      Text(nearest.failure!.displayMessage,
                          textAlign: TextAlign.center, style: t.bodyLarge),
                      TextButton(
                          onPressed: nearestNotifier.refresh,
                          child: const Text('Try again')),
                    ]),
                  ),
                )
              else if (nearest.items.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    child: Text(
                      'No places within 25 km of you yet.',
                      style: t.bodyLarge,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverList.separated(
                    itemCount: nearest.items.length +
                        (nearest.loadingMore ? 1 : 0) +
                        (nearestAtEnd ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, i) {
                      if (i >= nearest.items.length) {
                        if (nearest.loadingMore) {
                          return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(child: CircularProgressIndicator()));
                        }
                        return EndOfListFooter(
                          onSearch: () => context.go(AppRoutes.search),
                        );
                      }
                      final l = nearest.items[i];
                      return ListingCard(
                        listing: l,
                        distanceKm: l.distanceKm,
                        onTap: () => context.push(AppRoutes.listing(l.id)),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One tappable service (icon + label).
class _ServiceItem {
  const _ServiceItem(this.label, this.icon, this.onTap);

  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

/// Four equal service tiles in a row.
class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.items});

  final List<_ServiceItem> items;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                button: true,
                label: items[i].label,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: items[i].onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            height: 58,
                            width: 58,
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: p.line),
                            ),
                            child: Icon(items[i].icon, size: 24, color: p.ink),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: t.bodySmall?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.body,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CarouselSkeleton extends StatelessWidget {
  const _CarouselSkeleton();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: SizedBox(
        width: 290,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              height: 190,
              decoration: BoxDecoration(
                  color: p.placeholder,
                  borderRadius: BorderRadius.circular(16))),
          const SizedBox(height: 12),
          Container(
              height: 14,
              width: 180,
              decoration: BoxDecoration(
                  color: p.placeholder,
                  borderRadius: BorderRadius.circular(6))),
          const SizedBox(height: 8),
          Container(
              height: 12,
              width: 120,
              decoration: BoxDecoration(
                  color: p.placeholder,
                  borderRadius: BorderRadius.circular(6))),
        ]),
      ),
    );
  }
}

/// One promo / ad banner shown at the top of Home.
class PromoBanner {
  const PromoBanner({
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.icon,
    required this.colors,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String cta;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
}

/// Swipeable banner row with the next card peeking in and page dots below.
/// Place it in a SliverToBoxAdapter. File path suggestion:
/// lib/features/home/presentation/widgets/promo_banner_carousel.dart
class PromoBannerCarousel extends StatefulWidget {
  const PromoBannerCarousel({super.key, required this.banners});

  final List<PromoBanner> banners;

  @override
  State<PromoBannerCarousel> createState() => _PromoBannerCarouselState();
}

class _PromoBannerCarouselState extends State<PromoBannerCarousel> {
  static const _loopBase = 10000;

  PageController? _controller;
  Timer? _timer;
  late int _index;

  int get _initialPage => widget.banners.length < 2
      ? 0
      : (_loopBase ~/ widget.banners.length) * widget.banners.length;

  @override
  void initState() {
    super.initState();
    _index = _initialPage;
  }

  void _startAutoPlay() {
    _timer?.cancel();
    if (widget.banners.length < 2) return;
    // Respect the system "reduce motion" setting.
    if (MediaQuery.disableAnimationsOf(context)) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      final c = _controller;
      if (c == null || !c.hasClients) return;
      c.animateToPage(
        _index + 1,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startAutoPlay();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final width = MediaQuery.sizeOf(context).width;
    // Card = screen width - 40 (20px side margins), 12px gap, ~8px peek of the next one.
    _controller ??= PageController(
      viewportFraction: (width - 28) / width,
      initialPage: _initialPage,
    );
    final realIndex =
        widget.banners.isEmpty ? 0 : _index % widget.banners.length;
    final cardWidth = (width - 28) - 12;
    // Size the carousel from the real text layout so small screens and large
    // text scaling never clip the banner content.
    final bannerHeight = widget.banners.isEmpty
        ? 168.0
        : widget.banners
            .map((b) => _measureBannerHeight(context, b, cardWidth))
            .reduce(math.max)
            .clamp(168.0, double.infinity);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Listener(
          // Pause while the user is touching the banners, resume after.
          onPointerDown: (_) => _timer?.cancel(),
          onPointerUp: (_) => _startAutoPlay(),
          onPointerCancel: (_) => _startAutoPlay(),
          child: SizedBox(
            height: bannerHeight,
            child: PageView.builder(
              controller: _controller,
              // Large itemCount makes the carousel loop seamlessly in both
              // directions instead of jumping back to the first banner.
              itemCount:
                  widget.banners.length < 2 ? widget.banners.length : null,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) {
                final banner = widget.banners[i % widget.banners.length];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _BannerCard(banner: banner),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.banners.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                height: 6,
                width: i == realIndex ? 20 : 6,
                decoration: BoxDecoration(
                  color: i == realIndex ? p.primary : p.placeholder,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner});

  final PromoBanner banner;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: banner.colors,
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Stack(
          children: [
            Positioned(right: -30, top: -30, child: _circle(150, 0.12)),
            Positioned(right: 30, bottom: -50, child: _circle(110, 0.08)),
            Positioned(
              right: 20,
              top: 20,
              child: Icon(banner.icon, size: 40, color: Colors.white),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 52),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              banner.title,
                              style: _bannerTitleStyle(t),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              banner.subtitle,
                              style: _bannerSubtitleStyle(t),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: banner.onTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF14151A),
                        elevation: 0,
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: Text(banner.cta),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


TextStyle? _bannerTitleStyle(TextTheme? t) => t?.titleLarge?.copyWith(
      color: Colors.white,
      fontSize: 21,
      fontWeight: FontWeight.w800,
      height: 1.15,
    );

TextStyle? _bannerSubtitleStyle(TextTheme? t) => t?.bodySmall?.copyWith(
      color: Colors.white,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.35,
    );

/// Measures the banner's real content height for the given card width and the
/// current text scale, so the PageView can grow instead of overflowing.
double _measureBannerHeight(BuildContext context, PromoBanner banner, double cardWidth) {
  final t = Theme.of(context).textTheme;
  final scaler = MediaQuery.textScalerOf(context);
  final contentWidth = (cardWidth - 40 - 52).clamp(80.0, 600.0);
  double textHeight(String text, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: contentWidth);
    return painter.height;
  }

  final titleHeight = textHeight(banner.title, _bannerTitleStyle(t));
  final subtitleHeight = textHeight(banner.subtitle, _bannerSubtitleStyle(t));
  final buttonHeight = math.max(
    38.0,
    textHeight(banner.cta, const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)) + 20,
  );
  final total = 20 + titleHeight + 6 + subtitleHeight + 12 + buttonHeight + 20;
  return total.ceilToDouble() + 2;
}

Widget _circle(double size, double alpha) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
