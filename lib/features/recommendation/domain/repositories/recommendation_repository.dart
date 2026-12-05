import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/recommendation/domain/entities/recommendation.dart';

abstract interface class RecommendationRepository {
  Future<Result<PageResult<ListingSummary>>> getHomeRecommendations({
    required RecommendationMode mode,
    ListingFilter filter,
    PageRequest page,
  });
}
