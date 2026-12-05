import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';
import 'package:hamrospace/features/review/domain/repositories/review_repository.dart';

class CreateReview {
  const CreateReview(this._repo);
  final ReviewRepository _repo;
  Future<Result<Review>> call(ReviewCreateParams params) => _repo.create(params);
}

class GetListingReviews {
  const GetListingReviews(this._repo);
  final ReviewRepository _repo;
  Future<Result<PageResult<Review>>> call(String listingId, {PageRequest page = const PageRequest()}) =>
      _repo.forListing(listingId, page);
}

class UploadReviewImages {
  const UploadReviewImages(this._repo);
  final ReviewRepository _repo;
  Future<Result<List<String>>> call(String bookingId, List<String> filePaths) => _repo.uploadImages(bookingId, filePaths);
}
