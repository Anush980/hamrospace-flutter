import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/review/data/datasources/review_remote_data_source.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';
import 'package:hamrospace/features/review/domain/repositories/review_repository.dart';

class ReviewRepositoryImpl implements ReviewRepository {
  const ReviewRepositoryImpl(this._remote);
  final ReviewRemoteDataSource _remote;

  @override
  Future<Result<Review>> create(ReviewCreateParams params) => guard(() => _remote.create(params));

  @override
  Future<Result<PageResult<Review>>> forListing(String listingId, PageRequest page) =>
      guard(() => _remote.forListing(listingId, page));

  @override
  Future<Result<List<String>>> uploadImages(String bookingId, List<String> filePaths) =>
      guard(() => _remote.uploadImages(bookingId, filePaths));
}
