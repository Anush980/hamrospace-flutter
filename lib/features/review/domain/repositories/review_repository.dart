import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';

abstract interface class ReviewRepository {
  Future<Result<Review>> create(ReviewCreateParams params);

  /// Uploads up to 3 review photos and returns their object keys.
  Future<Result<List<String>>> uploadImages(String bookingId, List<String> filePaths);
  Future<Result<PageResult<Review>>> forListing(String listingId, PageRequest page);
}
