class Review {
  const Review({
    required this.id,
    required this.listingId,
    required this.authorId,
    required this.rating,
    this.authorName,
    this.comment,
    this.hidden = false,
    this.createdAt,
    this.imageUrls = const [],
  });

  final String id;
  final String listingId;
  final String authorId;
  final String? authorName;
  final int rating; // 1..5
  final String? comment;
  final bool hidden;
  final DateTime? createdAt;
  final List<String> imageUrls;
}

/// POST /reviews: only for a completed booking.
class ReviewCreateParams {
  const ReviewCreateParams({
    required this.bookingId,
    required this.listingId,
    required this.rating,
    this.comment,
    this.imageObjectKeys = const [],
  });

  final String bookingId;
  final String listingId;
  final int rating; // 1..5
  final String? comment; // max 2000 chars

  /// Keys returned by the image upload step (max 3).
  final List<String> imageObjectKeys;
}
