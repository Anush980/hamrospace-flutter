import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/utils/privacy.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/widgets/save_button.dart';

/// Card for the horizontal "Recommended for you" carousel.
class NearbyCard extends StatelessWidget {
  const NearbyCard({super.key, required this.listing, required this.onTap});
  final ListingSummary listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final fallback = Container(
        color: p.placeholder,
        alignment: Alignment.center,
        child: Icon(Icons.home_work_outlined, color: p.muted, size: 36));
    final hasRating = listing.averageRating != null && listing.reviewCount > 0;
    return SizedBox(
      width: 290,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 190,
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                (listing.coverImageUrl == null ||
                        listing.coverImageUrl!.isEmpty)
                    ? fallback
                    : CachedNetworkImage(
                        imageUrl: resolveMediaUrl(listing.coverImageUrl!),
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: p.placeholder),
                        errorWidget: (_, __, ___) => fallback,
                      ),
                Positioned(
                    right: 4, top: 4, child: SaveButton(listingId: listing.id)),
                if (listing.negotiable)
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.verifiedBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Negotiable',
                        style: t.labelMedium?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: p.verified,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(999)),
                    child: Text(
                        formatRs(listing.rent) + ' ' + listing.pricingType.unit,
                        style: t.labelMedium?.copyWith(
                            fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: Text(listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall)),
            if (hasRating)
              Text('\u2605 ${listing.averageRating!.toStringAsFixed(1)}',
                  style: t.labelMedium),
          ]),
          const SizedBox(height: 2),
          Text(
              listing.distanceKm != null
                  ? '${listing.displayArea} \u00b7 ${listing.distanceKm!.toStringAsFixed(1)} km away'
                  : listing.displayArea,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall),
        ]),
      ),
    );
  }
}
