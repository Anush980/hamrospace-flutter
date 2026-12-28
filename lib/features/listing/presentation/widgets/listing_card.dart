import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/widgets/state_views.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/widgets/save_button.dart';

/// Property card from the Home feed (M5): image, title + rating, address, tags, price.
class ListingCard extends StatelessWidget {
  const ListingCard({super.key, required this.listing, this.onTap, this.extraTags = const [], this.distanceKm});

  final ListingSummary listing;
  final VoidCallback? onTap;
  final List<Widget> extraTags;
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final hasRating = listing.averageRating != null && listing.reviewCount > 0;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
        boxShadow: [BoxShadow(color: p.shadow, blurRadius: 12, offset: const Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 170,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _Cover(url: listing.coverImageUrl),
                    Positioned(right: 4, top: 4, child: SaveButton(listingId: listing.id)),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: p.ink,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          listing.typeLabel,
                          style: t.labelMedium?.copyWith(fontSize: 12, color: p.canvas),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(listing.title,
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          hasRating
                              ? '\u2605 ${listing.averageRating!.toStringAsFixed(1)} (${listing.reviewCount})'
                              : 'New',
                          style: t.labelMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                        distanceKm == null
                            ? listing.displayArea
                            : '${listing.displayArea} \u00b7 ${distanceKm!.toStringAsFixed(1)} km away',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: p.body)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      if (listing.verified) const AppTag('Verified host', verifiedHost: true),
                      if (listing.negotiable) const AppTag('Negotiable', verified: true),
                      if (listing.specifications.isEmpty) AppTag(listing.roomType.label) else AppTag(listing.isForSale ? 'For sale' : 'For rent'),
                      ...extraTags,
                    ]),
                    const SizedBox(height: 10),
                    Text.rich(TextSpan(children: [
                      TextSpan(
                        text: formatRs(listing.rent),
                        style: t.titleLarge?.copyWith(fontSize: 18),
                      ),
                      TextSpan(
                        text: '  ${listing.pricingType.unit}',
                        style: t.bodySmall?.copyWith(color: p.muted),
                      ),
                    ])),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fallback = Container(
      color: p.placeholder,
      alignment: Alignment.center,
      child: Icon(Icons.home_work_outlined, size: 36, color: p.muted),
    );
    if (url == null || url!.isEmpty) return fallback;
    return CachedNetworkImage(
      imageUrl: resolveMediaUrl(url!),
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (_, __) => Container(color: p.placeholder),
      errorWidget: (_, __, ___) => fallback,
    );
  }
}

/// Loading placeholder shaped like [ListingCard].
class ListingCardSkeleton extends StatelessWidget {
  const ListingCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: p.placeholder, borderRadius: BorderRadius.circular(6)),
        );
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 170, color: p.placeholder),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [bar(180, 16), const SizedBox(height: 10), bar(120, 12), const SizedBox(height: 14), bar(90, 18)],
            ),
          ),
        ],
      ),
    );
  }
}

class ListingListSkeleton extends StatelessWidget {
  const ListingListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: const [
          ListingCardSkeleton(),
          SizedBox(height: 14),
          ListingCardSkeleton(),
          SizedBox(height: 14),
          ListingCardSkeleton(),
        ],
      );
}
