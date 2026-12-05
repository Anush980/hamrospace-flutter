import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/presentation/widgets/listing_card.dart';
import 'package:hamrospace/features/saved/presentation/providers/saved_providers.dart';

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(savedFeedProvider);
    final notifier = ref.read(savedFeedProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: PagedList<ListingSummary>(
        state: state,
        onRefresh: notifier.refresh,
        onLoadMore: notifier.loadMore,
        skeleton: const ListingListSkeleton(),
        empty: const EmptyView(
          icon: Icons.bookmark_border_rounded,
          title: 'No saved places yet',
          message: 'Tap the bookmark on a place to keep it here.',
        ),
        itemBuilder: (context, listing) => ListingCard(
          listing: listing,
          onTap: () => context.push(AppRoutes.listing(listing.id)),
        ),
      ),
    );
  }
}
