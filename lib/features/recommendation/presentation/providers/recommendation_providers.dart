import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/recommendation/data/datasources/recommendation_remote_data_source.dart';
import 'package:hamrospace/features/recommendation/data/repositories/recommendation_repository_impl.dart';
import 'package:hamrospace/features/recommendation/domain/entities/recommendation.dart';
import 'package:hamrospace/features/recommendation/domain/repositories/recommendation_repository.dart';
import 'package:hamrospace/features/recommendation/domain/usecases/get_home_recommendations.dart';
import 'package:latlong2/latlong.dart';

class _MockRecommendationRepository implements RecommendationRepository {
  _MockRecommendationRepository() : _listing = MockListingRepository();
  final MockListingRepository _listing;

  @override
  Future<Result<PageResult<ListingSummary>>> getHomeRecommendations({
    required RecommendationMode mode,
    ListingFilter filter = ListingFilter.empty,
    PageRequest page = const PageRequest(),
  }) async {
    final wantsDistance = mode == RecommendationMode.nearest &&
        filter.latitude != null &&
        filter.longitude != null;
    final wantsPrice = page.sortBy == 'rent';

    // Mock mode has no ranking service; reuse local search behavior unless the
    // requested order has to be applied to the whole result set first.
    if (!wantsDistance && !wantsPrice) {
      return _listing.search(filter, page);
    }

    final all = await _listing.search(filter, const PageRequest(size: 50));
    switch (all) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        final sorted = [...data.items];
        if (wantsPrice) {
          final descending = page.sortDirection?.toLowerCase() == 'desc';
          sorted.sort((a, b) => descending
              ? b.rent.compareTo(a.rent)
              : a.rent.compareTo(b.rent));
        } else {
          const distance = Distance();
          final origin = LatLng(filter.latitude!, filter.longitude!);
          sorted.sort((a, b) => _distanceKm(distance, origin, a)
              .compareTo(_distanceKm(distance, origin, b)));
        }

        final start = page.page * page.size;
        final items = start >= sorted.length
            ? <ListingSummary>[]
            : sorted.skip(start).take(page.size).toList();
        final totalPages =
            sorted.isEmpty ? 0 : (sorted.length / page.size).ceil();
        return Success(PageResult(
          items: items,
          page: page.page,
          size: page.size,
          totalElements: sorted.length,
          totalPages: totalPages,
          hasNext: page.page + 1 < totalPages,
          hasPrevious: page.page > 0,
        ));
    }
  }

  double _distanceKm(Distance distance, LatLng origin, ListingSummary listing) {
    final lat = listing.latitude;
    final lng = listing.longitude;
    if (lat == null || lng == null) return double.infinity;
    return distance(origin, LatLng(lat, lng)) / 1000;
  }
}

final recommendationRepositoryProvider =
    Provider<RecommendationRepository>((ref) {
  if (AppConfig.useMockApi) return _MockRecommendationRepository();
  return RecommendationRepositoryImpl(
    RecommendationRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final getHomeRecommendationsProvider = Provider((ref) {
  return GetHomeRecommendations(ref.watch(recommendationRepositoryProvider));
});
