import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/widgets/guest_gate.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/widgets/listing_card.dart';

/// Host tab (M22 "My listings"): `GET /v1/listings/me`.
/// Adding a listing (M11-M14) comes in the next phase.
class HostScreen extends ConsumerWidget {
  const HostScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final authed = ref.watch(authControllerProvider.select((s) => s.status)) == AuthStatus.authenticated;
    if (!authed) {
      return const GuestGate(
        icon: Icons.add_home_outlined,
        title: 'Host',
        message: 'Log in to list your place and manage your listings.',
        from: AppRoutes.host,
      );
    }
    final state = ref.watch(myListingsProvider);
    final notifier = ref.read(myListingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My listings'),
        actions: [
          IconButton(
            tooltip: 'Add listing',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => context.push(AppRoutes.newListing),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.newListing),
        backgroundColor: p.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add listing'),
      ),
      body: PagedList<ListingSummary>(
        state: state,
        onRefresh: notifier.refresh,
        onLoadMore: notifier.loadMore,
        skeleton: const ListingListSkeleton(),
        empty: const EmptyView(
          icon: Icons.add_home_outlined,
          title: 'No listings yet',
          message: 'Tap "Add listing" to put your place on HamroSpace.',
        ),
        itemBuilder: (context, l) => ListingCard(
          listing: l,
          onTap: () => context.push(AppRoutes.listing(l.id)),
          extraTags: [
            if (!l.active) const AppTag('Paused'),
            if (!l.available) const AppTag('Unavailable'),
            if (l.rejectionReason != null && l.rejectionReason!.isNotEmpty)
              AppTag('Rejected', color: p.primarySoftText, background: p.primarySoft),
          ],
        ),
      ),
    );
  }
}
