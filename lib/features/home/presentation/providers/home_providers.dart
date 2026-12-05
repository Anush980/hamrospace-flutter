import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/pagination/paged_notifier.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/recommendation/domain/entities/recommendation.dart';
import 'package:hamrospace/features/recommendation/presentation/providers/recommendation_providers.dart';

class HomeLocation {
  const HomeLocation(
      {this.loading = false, this.denied = false, this.point, this.label});
  final bool loading;
  final bool denied;
  final GeoPoint? point;

  /// Short readable place, e.g. "Kamalpokhari, Kathmandu".
  final String? label;
}

/// Where the user is, used for the greeting line and the nearest feed. One GPS fix per load, no tracking.
class HomeLocationController extends Notifier<HomeLocation> {
  @override
  HomeLocation build() {
    Future.microtask(load);
    return const HomeLocation(loading: true);
  }

  Future<void> load() async {
    state = const HomeLocation(loading: true);
    final r = await ref.read(locationServiceProvider).currentLocation();
    switch (r) {
      case Err():
        state = const HomeLocation(denied: true);
      case Success(:final data):
        state = HomeLocation(point: data);
        final address = await ref
            .read(reverseGeocoderProvider)
            .addressFor(data.latitude, data.longitude);
        state = HomeLocation(point: data, label: _short(address));
    }
  }

  static String? _short(String? address) {
    if (address == null) return null;
    final parts = address
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return null;
    return parts.take(2).join(', ');
  }
}

final homeLocationProvider =
    NotifierProvider<HomeLocationController, HomeLocation>(
        HomeLocationController.new);

/// Owns the scroll position so the Home tab can jump back to the top.
final homeScrollControllerProvider = Provider<ScrollController>((ref) {
  final controller = ScrollController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// Reloads the location and both home feeds.
Future<void> refreshHome(WidgetRef ref) async {
  ref.read(homeLocationProvider.notifier).load();
  await Future.wait([
    ref.read(recommendedFeedProvider.notifier).refresh(),
    ref.read(nearestFeedProvider.notifier).refresh(),
  ]);
}

/// "Recommended for you": the best-match home feed.
class RecommendedFeedNotifier extends PagedNotifier<ListingSummary> {
  @override
  Future<Result<PageResult<ListingSummary>>> fetchPage(int page) =>
      ref.read(getHomeRecommendationsProvider)(
        mode: RecommendationMode.bestMatch,
        page: PageRequest(page: page, size: AppConfig.defaultPageSize),
      );
}

final recommendedFeedProvider =
    NotifierProvider<RecommendedFeedNotifier, PagedState<ListingSummary>>(
        RecommendedFeedNotifier.new);

/// "Nearest to you": distance-ranked listings around the current location.
///
/// Returns an empty page while the location is loading or unavailable so the
/// section can show a friendly location prompt instead of duplicating the
/// recommended feed.
class NearestFeedNotifier extends PagedNotifier<ListingSummary> {
  @override
  PagedState<ListingSummary> build() {
    ref.watch(homeLocationProvider.select((l) => l.point));
    return super.build();
  }

  @override
  Future<Result<PageResult<ListingSummary>>> fetchPage(int page) {
    final point = ref.read(homeLocationProvider).point;
    if (point == null) {
      return Future.value(Success(PageResult(
        items: const [],
        page: page,
        size: AppConfig.defaultPageSize,
        totalElements: 0,
        totalPages: 0,
        hasNext: false,
        hasPrevious: false,
      )));
    }

    return ref.read(getHomeRecommendationsProvider)(
      mode: RecommendationMode.nearest,
      filter: ListingFilter(
        latitude: point.latitude,
        longitude: point.longitude,
        radiusKm: 25,
      ),
      page: PageRequest(page: page, size: AppConfig.defaultPageSize),
    );
  }
}

final nearestFeedProvider =
    NotifierProvider<NearestFeedNotifier, PagedState<ListingSummary>>(
        NearestFeedNotifier.new);
