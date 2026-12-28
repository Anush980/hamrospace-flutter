import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/pagination/paged_notifier.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/utils/privacy.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/recommendation/domain/entities/recommendation.dart';
import 'package:hamrospace/features/recommendation/presentation/providers/recommendation_providers.dart';
import 'package:latlong2/latlong.dart';

/// Filters shared by the Search tab's list and map views.
class SearchFilterController extends Notifier<ListingFilter> {
  @override
  ListingFilter build() => ListingFilter.empty;

  void update(ListingFilter filter) => state = filter;

  void setKeyword(String value) {
    final k = value.trim();
    state = state.copyWith(keyword: k.isEmpty ? null : k);
  }

  /// Clears every filter except the typed keyword.
  void clearFilters() => state = ListingFilter(keyword: state.keyword);

  void reset() => state = ListingFilter.empty;
}

final searchFilterProvider =
    NotifierProvider<SearchFilterController, ListingFilter>(
        SearchFilterController.new);

class SearchSortController extends Notifier<SearchSort> {
  @override
  SearchSort build() => SearchSort.bestMatch;

  void setSort(SearchSort sort) => state = sort;

  void reset() => state = SearchSort.bestMatch;
}

final searchSortProvider = NotifierProvider<SearchSortController, SearchSort>(
    SearchSortController.new);

/// Bumped when the user re-taps the Search tab to return to the default screen.
final searchResetTickProvider = StateProvider<int>((ref) => 0);

const _kSearchHistoryKey = 'search_history';
const _kSearchHistoryMax = 5;

class SearchHistoryController extends Notifier<List<String>> {
  @override
  List<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final stored = prefs.getStringList(_kSearchHistoryKey) ?? const <String>[];
    final recent = stored.take(_kSearchHistoryMax).toList();
    if (recent.length != stored.length) {
      prefs.setStringList(_kSearchHistoryKey, recent);
    }
    return recent;
  }

  Future<void> add(String term) async {
    final t = term.trim();
    if (t.isEmpty) return;
    final next = [
      t,
      ...state.where((e) => e.toLowerCase() != t.toLowerCase()),
    ].take(_kSearchHistoryMax).toList();
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_kSearchHistoryKey, next);
  }

  Future<void> remove(String term) async {
    final next = state.where((e) => e != term).toList();
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_kSearchHistoryKey, next);
  }

  Future<void> clear() async {
    state = const [];
    await ref.read(sharedPreferencesProvider).remove(_kSearchHistoryKey);
  }
}

final searchHistoryProvider =
    NotifierProvider<SearchHistoryController, List<String>>(
        SearchHistoryController.new);

/// The compact sort row under the Search / Map switch.
enum SearchSort {
  bestMatch,
  nearest,
  priceLowToHigh,
  priceHighToLow;

  bool get isNearest => this == SearchSort.nearest;

  bool get isPrice =>
      this == SearchSort.priceLowToHigh || this == SearchSort.priceHighToLow;

  /// Price is still the normal best-match feed; only the order changes.
  RecommendationMode get mode =>
      isNearest ? RecommendationMode.nearest : RecommendationMode.bestMatch;

  String? get sortBy => isPrice ? 'rent' : null;

  String? get sortDirection => switch (this) {
        SearchSort.priceLowToHigh => 'asc',
        SearchSort.priceHighToLow => 'desc',
        _ => null,
      };
}

/// Number of active filters (keyword not counted) for the badge on the filter button.
int activeFilterCount(ListingFilter f) =>
    ((f.minPrice != null || f.maxPrice != null) ? 1 : 0) +
    (f.listingTypeId != null ? 1 : 0) +
    (f.purpose != null ? 1 : 0) +
    (f.bookingMode != null ? 1 : 0) +
    (f.verifiedOnly == true ? 1 : 0) +
    (f.amenityIds.isNotEmpty ? 1 : 0) +
    (f.latitude != null ? 1 : 0);

/// List-mode results. Reloads whenever filters or recommendation mode change.
class SearchResultsNotifier extends PagedNotifier<ListingSummary> {
  @override
  PagedState<ListingSummary> build() {
    ref.watch(searchFilterProvider);
    ref.watch(searchSortProvider);
    // Nearest uses the spot picked on the Map tab when the filter has no
    // explicit location, so changing that spot refreshes the list too.
    ref.watch(mapSearchProvider.select((s) => s.center));
    ref.watch(mapSearchProvider.select((s) => s.radiusKm));
    return super.build();
  }

  @override
  Future<Result<PageResult<ListingSummary>>> fetchPage(int page) {
    final sort = ref.read(searchSortProvider);
    final filter = ref.read(searchFilterProvider);
    final pageRequest = PageRequest(
      page: page,
      size: AppConfig.defaultPageSize,
      sortBy: sort.sortBy,
      sortDirection: sort.sortDirection,
    );

    if (!sort.isNearest) {
      return ref.read(getHomeRecommendationsProvider)(
        mode: sort.mode,
        filter: filter,
        page: pageRequest,
      );
    }

    // Prefer an explicit location filter. Otherwise use the spot the user
    // confirmed on the Map tab. Never fall back to the device location: nearest
    // is only meaningful around a place the user chose.
    final map = ref.read(mapSearchProvider);
    final hasFilterPoint = filter.latitude != null && filter.longitude != null;
    final point = hasFilterPoint
        ? GeoPoint(filter.latitude!, filter.longitude!)
        : map.center;

    if (point == null) {
      return ref.read(getHomeRecommendationsProvider)(
        mode: RecommendationMode.bestMatch,
        filter: filter,
        page: pageRequest,
      );
    }

    return ref.read(getHomeRecommendationsProvider)(
      mode: RecommendationMode.nearest,
      filter: filter.copyWith(
        latitude: point.latitude,
        longitude: point.longitude,
        radiusKm: filter.radiusKm ?? (hasFilterPoint ? 15 : map.radiusKm),
      ),
      page: pageRequest,
    );
  }
}

final searchResultsProvider =
    NotifierProvider<SearchResultsNotifier, PagedState<ListingSummary>>(
        SearchResultsNotifier.new);

// ---------------------------------------------------------------------------
// Map search
// ---------------------------------------------------------------------------

class MappedListing {
  const MappedListing({
    required this.listing,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
  });
  final ListingSummary listing;
  final double latitude;
  final double longitude;
  final double distanceKm;

  LatLng get point => LatLng(latitude, longitude);
}

class MapSearchState {
  const MapSearchState({
    this.center,
    this.radiusKm = 5,
    this.loading = false,
    this.failure,
    this.results = const [],
    this.selectedId,
    this.searched = false,
    this.address,
    this.showMap = false,
  });

  final GeoPoint? center;

  /// After confirming a spot the results open as a list; true switches to the map view.
  final bool showMap;

  /// Readable name of the confirmed search spot.
  final String? address;
  final double radiusKm;
  final bool loading;
  final Failure? failure;
  final List<MappedListing> results;
  final String? selectedId;
  final bool searched;

  MappedListing? get selected {
    for (final r in results) {
      if (r.listing.id == selectedId) return r;
    }
    return null;
  }

  MapSearchState copyWith({
    GeoPoint? center,
    double? radiusKm,
    bool? loading,
    Failure? failure,
    bool clearFailure = false,
    List<MappedListing>? results,
    String? selectedId,
    bool clearSelected = false,
    bool? searched,
    String? address,
    bool? showMap,
  }) =>
      MapSearchState(
        center: center ?? this.center,
        radiusKm: radiusKm ?? this.radiusKm,
        loading: loading ?? this.loading,
        failure: clearFailure ? null : (failure ?? this.failure),
        results: results ?? this.results,
        selectedId: clearSelected ? null : (selectedId ?? this.selectedId),
        searched: searched ?? this.searched,
        address: address ?? this.address,
        showMap: showMap ?? this.showMap,
      );
}

/// "Search this area": finds listings within [radiusKm] of a point and places them on the map.
///
/// The backend's listing summary has no coordinates yet, so positions are fetched from each
/// listing's detail (10 at a time) and cached. Once the API adds latitude/longitude to the
/// summary, this makes a single request automatically.
class MapSearchNotifier extends Notifier<MapSearchState> {
  final Map<String, (double, double)> _coords = {};
  int _generation = 0;

  @override
  MapSearchState build() {
    // Keyword / price / amenity / mode changes re-run the search at the current spot.
    ref.listen(searchFilterProvider, (_, __) {
      final c = state.center;
      if (c != null && state.searched) searchAt(c.latitude, c.longitude);
    });
    ref.listen(searchSortProvider, (_, __) {
      final c = state.center;
      if (c != null && state.searched) searchAt(c.latitude, c.longitude);
    });
    return const MapSearchState();
  }

  void setAddress(String? address) => state = state.copyWith(address: address);

  void setShowMap(bool value) => state = state.copyWith(showMap: value);

  /// Back to the "choose a spot" step (keeps the radius and last spot).
  void resetToPicking() {
    _generation++;
    state = MapSearchState(
        radiusKm: state.radiusKm, center: state.center, address: state.address);
  }

  /// Full reset to the initial "no location / default search" state.
  void reset() {
    _generation++;
    state = const MapSearchState();
  }

  void select(String? id) => state = id == null
      ? state.copyWith(clearSelected: true)
      : state.copyWith(selectedId: id);

  void setRadius(double km) {
    state = state.copyWith(radiusKm: km);
    final c = state.center;
    if (c != null) searchAt(c.latitude, c.longitude);
  }

  Future<void> searchAt(double lat, double lng) async {
    final gen = ++_generation;
    state = state.copyWith(
      center: GeoPoint(lat, lng),
      loading: true,
      clearFailure: true,
      clearSelected: true,
      searched: true,
    );

    final filter = ref
        .read(searchFilterProvider)
        .copyWith(latitude: lat, longitude: lng, radiusKm: state.radiusKm);
    final sort = ref.read(searchSortProvider);
    final result = await ref.read(getHomeRecommendationsProvider)(
      mode: sort.mode,
      filter: filter,
      page: const PageRequest(size: 50),
    );
    if (gen != _generation) return;

    switch (result) {
      case Err(:final failure):
        state =
            state.copyWith(loading: false, failure: failure, results: const []);
      case Success(:final data):
        final mapped = await _withCoordinates(data.items, lat, lng);
        if (gen != _generation) return;
        state = state.copyWith(loading: false, results: mapped);
    }
  }

  Future<List<MappedListing>> _withCoordinates(
      List<ListingSummary> items, double lat, double lng) async {
    final missing = items
        .where((l) => l.latitude == null && !_coords.containsKey(l.id))
        .toList();
    final getDetail = ref.read(getListingDetailProvider);
    for (var i = 0; i < missing.length; i += 10) {
      final batch = missing.skip(i).take(10);
      final results = await Future.wait(batch.map((l) => getDetail(l.id)));
      for (final r in results) {
        if (r is Success<ListingDetail>) {
          _coords[r.data.id] = (r.data.latitude, r.data.longitude);
        }
      }
    }

    const distance = Distance();
    final origin = LatLng(lat, lng);
    final out = <MappedListing>[];
    for (final l in items) {
      final la = l.latitude ?? _coords[l.id]?.$1;
      final lo = l.longitude ?? _coords[l.id]?.$2;
      if (la == null || lo == null) continue;
      if (la.abs() < 0.0001 && lo.abs() < 0.0001) continue; // no real location
      // Pins are drawn at an approximate spot, never on the real entrance.
      final shown = fuzzPoint(l.id, la, lo);
      out.add(MappedListing(
        listing: l,
        latitude: shown.latitude,
        longitude: shown.longitude,
        distanceKm: l.distanceKm ?? (distance(origin, LatLng(la, lo)) / 1000),
      ));
    }
    // Nearest mode is already ordered by backend distance; keep a stable distance
    // sort as a fallback for best-match map results.
    out.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return out;
  }
}

final mapSearchProvider =
    NotifierProvider<MapSearchNotifier, MapSearchState>(MapSearchNotifier.new);
