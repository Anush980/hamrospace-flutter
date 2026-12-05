import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/features/review/data/datasources/review_remote_data_source.dart';
import 'package:hamrospace/features/review/data/repositories/review_repository_impl.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';
import 'package:hamrospace/features/review/domain/repositories/review_repository.dart';
import 'package:hamrospace/features/review/domain/usecases/review_usecases.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  if (AppConfig.useMockApi) return MockReviewRepository();
  return ReviewRepositoryImpl(ReviewRemoteDataSource(ref.watch(apiClientProvider), ref.watch(presignedUploaderProvider)));
});

final createReviewProvider = Provider((ref) => CreateReview(ref.watch(reviewRepositoryProvider)));
final uploadReviewImagesProvider =
    Provider((ref) => UploadReviewImages(ref.watch(reviewRepositoryProvider)));
final getListingReviewsProvider =
    Provider((ref) => GetListingReviews(ref.watch(reviewRepositoryProvider)));

/// Up to 50 visible reviews for a listing (shared by detail + "all reviews").
final listingReviewsProvider =
    FutureProvider.autoDispose.family<List<Review>, String>((ref, listingId) async {
  final result = await ref.watch(getListingReviewsProvider)(
    listingId,
    page: const PageRequest(size: 50),
  );
  return result.fold((f) => throw f, (p) => p.items.where((r) => !r.hidden).toList());
});
