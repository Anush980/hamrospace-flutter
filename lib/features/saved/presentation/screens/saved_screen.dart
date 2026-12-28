import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/widgets/end_of_list_footer.dart';
import 'package:hamrospace/core/widgets/paged_list.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/saved/presentation/providers/saved_providers.dart';

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(savedFeedProvider);
    final notifier = ref.read(savedFeedProvider.notifier);
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final count = state.items.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved places')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!state.loading || state.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                '$count saved',
                style: t.bodySmall?.copyWith(color: p.muted),
              ),
            ),
          Expanded(
            child: PagedList<ListingSummary>(
              state: state,
              onRefresh: notifier.refresh,
              onLoadMore: notifier.loadMore,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              skeleton: const _SavedSkeleton(),
              empty: const EmptyView(
                icon: Icons.bookmark_border_rounded,
                title: 'Nothing saved yet',
                message: 'Tap the bookmark on any place to save it.',
              ),
              endFooter: EndOfListFooter(
                onSearch: () => context.go(AppRoutes.search),
              ),
              itemBuilder: (context, listing) => _SavedCard(
                listing: listing,
                onTap: () => context.push(AppRoutes.listing(listing.id)),
                onRemove: () async {
                  await ref.read(savedListingsProvider.notifier).toggle(listing.id);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedCard extends StatelessWidget {
  const _SavedCard({required this.listing, required this.onTap, required this.onRemove});
  final ListingSummary listing;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final imageUrl = listing.coverImageUrl == null ? null : resolveMediaUrl(listing.coverImageUrl!);
    final area = (listing.area != null && listing.area!.trim().isNotEmpty)
        ? listing.area!.trim()
        : listing.address;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 92,
                    height: 92,
                    child: imageUrl == null
                        ? Container(
                            color: p.surfaceAlt,
                            child: Icon(Icons.image_outlined, color: p.muted),
                          )
                        : CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(color: p.surfaceAlt),
                            errorWidget: (_, __, ___) => Container(
                              color: p.surfaceAlt,
                              child: Icon(Icons.image_outlined, color: p.muted),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.title,
                        style: t.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        area,
                        style: t.bodySmall?.copyWith(color: p.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${listing.typeLabel} · ${listing.isForSale ? 'For sale' : 'For rent'}',
                        style: t.bodySmall?.copyWith(color: p.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${formatRs(listing.rent)} ${listing.pricingType.unit}',
                        style: t.titleSmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    tooltip: 'Remove from saved',
                    onPressed: onRemove,
                    icon: Icon(Icons.bookmark_rounded, color: p.ink),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SavedSkeleton extends StatelessWidget {
  const _SavedSkeleton();
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget box({double? w, double h = 12, double r = 6}) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(r)),
        );
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: 4,
      itemBuilder: (_, __) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line),
        ),
        child: Row(
          children: [
            Container(width: 92, height: 92, decoration: BoxDecoration(color: p.surfaceAlt, borderRadius: BorderRadius.circular(12))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              box(w: 160, h: 14),
              const SizedBox(height: 8),
              box(w: 100),
              const SizedBox(height: 8),
              box(w: 120),
              const SizedBox(height: 10),
              box(w: 90, h: 14),
            ])),
          ],
        ),
      ),
    );
  }
}
