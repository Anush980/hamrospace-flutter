import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';

class ReviewModel {
  const ReviewModel._();

  static Review fromJson(Object? raw) {
    final j = asJson(raw);
    return Review(
      id: '${j['id']}',
      listingId: '${j['listingId']}',
      authorId: '${j['authorId']}',
      authorName: j['authorName'] as String?,
      rating: asInt(j['rating']) ?? 0,
      comment: j['comment'] as String?,
      hidden: j['hidden'] == true,
      createdAt: asDate(j['createdAt']),
      imageUrls: asStringList(j['imageUrls']),
    );
  }

  static Map<String, dynamic> createToJson(ReviewCreateParams p) => cleanBody({
        'bookingId': p.bookingId,
        'listingId': p.listingId,
        'rating': p.rating,
        'comment': (p.comment == null || p.comment!.trim().isEmpty) ? null : p.comment!.trim(),
        'imageObjectKeys': p.imageObjectKeys.isEmpty ? null : p.imageObjectKeys,
      });
}
