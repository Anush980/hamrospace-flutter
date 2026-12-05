import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/home/presentation/providers/home_providers.dart';
import 'package:hamrospace/features/home/presentation/widgets/home_services.dart';
import 'package:hamrospace/features/home/presentation/widgets/nearby_card.dart';
import 'package:hamrospace/features/home/presentation/widgets/rent_services.dart';
import 'package:hamrospace/features/listing/presentation/widgets/listing_card.dart';

/// Home: greeting + location, home services, rent services, recommended and nearest feeds.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final authed = ref.read(authControllerProvider).status == AuthStatus.authenticated;
      if (authed) {
        ref.read(notificationPermissionServiceProvider).requestIfNeeded();
      }
    });
  }

  Future<void> _refresh() => refreshHome(ref);

  @override
  Widget build(BuildContext context) {
    final scroll = ref.watch(homeScrollControllerProvider);
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final recommended = ref.watch(recommendedFeedProvider);
    final recommendedNotifier = ref.read(recommendedFeedProvider.notifier);
    final nearest = ref.watch(nearestFeedProvider);
    final nearestNotifier = ref.read(nearestFeedProvider.notifier);
    final loc = ref.watch(homeLocationProvider);
    final user = ref.watch(authControllerProvider.select((s) => s.user));

    final first = (user?.fullName ?? '').trim().split(RegExp(r'\s+')).first;
    final greeting = first.isEmpty ? 'Hello there!' : 'Hello $first!';
    final locationText = loc.label ??
        (loc.denied
            ? 'Choose your location'
            : (loc.loading ? 'Finding your location\u2026' : 'Your area'));

    Widget band() => Container(height: 10, color: p.surfaceAlt);
    Widget title(String text, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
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
              // Header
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
                                      size: 18, color: p.muted),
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
                      roundButton(Icons.search_rounded, 'Search',
                          () => context.go(AppRoutes.search)),
                      roundButton(Icons.bookmark_border_rounded, 'Saved places',
                          () => context.push(AppRoutes.saved)),
                    ]),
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

              SliverToBoxAdapter(child: title('Home Services')),
              const HomeServicesGrid(),
              const SliverToBoxAdapter(child: SizedBox(height: 22)),
              SliverToBoxAdapter(child: band()),

              SliverToBoxAdapter(child: title('Rent Services')),
              const SliverToBoxAdapter(child: RentServicesRow()),
              const SliverToBoxAdapter(child: SizedBox(height: 22)),
              SliverToBoxAdapter(child: band()),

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
              const SliverToBoxAdapter(child: SizedBox(height: 22)),
              SliverToBoxAdapter(child: band()),

              // Nearest to you
              SliverToBoxAdapter(
                child: title('Nearest to you'),
              ),
              if (loc.point == null && loc.loading)
                const SliverToBoxAdapter(
                    child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator())))
              else if (loc.point == null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    child: Text(
                      'Turn on location to see the places nearest to you.',
                      style: t.bodyLarge,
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
                    itemCount:
                        nearest.items.length + (nearest.loadingMore ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, i) {
                      if (i >= nearest.items.length) {
                        return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Center(child: CircularProgressIndicator()));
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
