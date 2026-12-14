import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

/// Compact horizontal card (thumbnail left) for map results and bottom sheets.
class ListingTile extends StatelessWidget {
  const ListingTile({
    super.key,
    required this.listing,
    this.distanceKm,
    this.onTap,
    this.onClose,
    this.showBadges = true,
  });
  final ListingSummary listing;
  final double? distanceKm;
  final VoidCallback? onTap;
  final VoidCallback? onClose;

  /// When false, hides the Negotiable chip and the trailing rating/"New" label.
  final bool showBadges;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final hasRating = listing.averageRating != null && listing.reviewCount > 0;
    final thumb = Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(color: p.placeholder, borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: (listing.coverImageUrl == null || listing.coverImageUrl!.isEmpty)
          ? Icon(Icons.home_work_outlined, color: p.muted)
          : CachedNetworkImage(
              imageUrl: resolveMediaUrl(listing.coverImageUrl!),
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Icon(Icons.home_work_outlined, color: p.muted),
            ),
    );
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.line),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              thumb,
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(listing.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    '${listing.propertyType.label}${distanceKm != null ? ' \u00b7 ${distanceKm!.toStringAsFixed(1)} km away' : ''}',
                    style: t.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(listing.displayArea, style: t.bodySmall?.copyWith(color: p.body), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  Row(children: [
                    Text(formatRs(listing.rent), style: t.titleSmall?.copyWith(fontSize: 15)),
                    Text(' ${listing.pricingType.unit}', style: t.bodySmall),
                    if (showBadges && listing.negotiable) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: p.verifiedBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Negotiable',
                          style: t.labelSmall?.copyWith(
                            color: p.verified,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (showBadges) ...[
                      const Spacer(),
                      Text(hasRating ? '\u2605 ${listing.averageRating!.toStringAsFixed(1)}' : 'New', style: t.labelMedium),
                    ],
                  ]),
                ]),
              ),
              if (onClose != null)
                Align(
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onTap: onClose,
                    child: Icon(Icons.close_rounded, size: 20, color: p.muted),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
