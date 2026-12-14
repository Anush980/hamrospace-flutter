import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/utils/formatters.dart';
import 'package:hamrospace/core/utils/media_url.dart';
import 'package:hamrospace/core/widgets/rating_stars.dart';
import 'package:hamrospace/features/listing/presentation/screens/listing_photo_viewer_screen.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});
  final Review review;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    final name = (review.authorName != null && review.authorName!.trim().isNotEmpty)
        ? review.authorName!.trim()
        : 'Guest';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: p.primarySoft,
            child: Text(name[0].toUpperCase(),
                style: t.titleSmall?.copyWith(color: p.primarySoftText, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: t.titleSmall),
              if (review.createdAt != null) Text(formatDate(review.createdAt!), style: t.bodySmall),
            ]),
          ),
          RatingStars(rating: review.rating.toDouble(), size: 16),
        ]),
        if (review.comment != null && review.comment!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(review.comment!.trim(), style: t.bodyMedium),
        ],
        if (review.imageUrls.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: review.imageUrls.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => ListingPhotoViewerScreen.show(
                  context,
                  imageUrls: review.imageUrls,
                  initialIndex: i,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(
                    imageUrl: resolveMediaUrl(review.imageUrls[i]),
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(width: 72, height: 72, color: p.placeholder),
                    errorWidget: (_, __, ___) => Container(width: 72, height: 72, color: p.placeholder, child: Icon(Icons.image_not_supported_outlined, color: p.muted)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}
