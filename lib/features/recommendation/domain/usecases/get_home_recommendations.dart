import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/recommendation/domain/entities/recommendation.dart';
import 'package:hamrospace/features/recommendation/domain/repositories/recommendation_repository.dart';

class GetHomeRecommendations {
  const GetHomeRecommendations(this._repo);
  final RecommendationRepository _repo;

  Future<Result<PageResult<ListingSummary>>> call({
    RecommendationMode mode = RecommendationMode.bestMatch,
    ListingFilter filter = ListingFilter.empty,
    PageRequest page = const PageRequest(),
  }) =>
      _repo.getHomeRecommendations(mode: mode, filter: filter, page: page);
}
