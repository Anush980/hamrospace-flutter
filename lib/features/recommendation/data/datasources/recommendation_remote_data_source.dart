import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/listing/data/models/listing_model.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/recommendation/data/models/recommendation_model.dart';
import 'package:hamrospace/features/recommendation/domain/entities/recommendation.dart';

class RecommendationRemoteDataSource {
  const RecommendationRemoteDataSource(this._api);
  final ApiClient _api;

  Future<PageResult<ListingSummary>> getHomeRecommendations({
    RecommendationMode mode = RecommendationMode.bestMatch,
    ListingFilter filter = ListingFilter.empty,
    PageRequest page = const PageRequest(),
  }) {
    return _api.get(
      ApiEndpoints.recommendationsHome,
      query: {
        'mode': mode.apiValue,
        ...ListingModel.filterToQuery(filter),
        ...page.toQuery(),
      },
      parse: (d) => PageResult.fromJson(d, RecommendationModel.fromJson),
    );
  }
}
