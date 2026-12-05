import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/recommendation/data/datasources/recommendation_remote_data_source.dart';
import 'package:hamrospace/features/recommendation/domain/entities/recommendation.dart';
import 'package:hamrospace/features/recommendation/domain/repositories/recommendation_repository.dart';

class RecommendationRepositoryImpl implements RecommendationRepository {
  const RecommendationRepositoryImpl(this._remote);
  final RecommendationRemoteDataSource _remote;

  @override
  Future<Result<PageResult<ListingSummary>>> getHomeRecommendations({
    required RecommendationMode mode,
    ListingFilter filter = ListingFilter.empty,
    PageRequest page = const PageRequest(),
  }) =>
      guard(() => _remote.getHomeRecommendations(
            mode: mode,
            filter: filter,
            page: page,
          ));
}
