import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/home/presentation/providers/home_providers.dart';
import 'package:hamrospace/features/home_service/data/datasources/home_service_remote_data_source.dart';
import 'package:hamrospace/features/home_service/data/repositories/home_service_repository.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';

final homeServiceRepositoryProvider = Provider<HomeServiceRepository>((ref) {
  return HomeServiceRepository(
      HomeServiceRemoteDataSource(ref.watch(apiClientProvider)));
});

final serviceCategoriesProvider =
    FutureProvider<List<ServiceCategory>>((ref) async {
  final res = await ref.watch(homeServiceRepositoryProvider).getCategories();
  return res.fold((f) => throw f, (d) => d);
});

final serviceOfferingTemplatesProvider = FutureProvider.autoDispose
    .family<List<ServiceOfferingTemplate>, String?>((ref, categoryId) async {
  final res = await ref
      .watch(homeServiceRepositoryProvider)
      .getTemplates(categoryId: categoryId);
  return res.fold((f) => throw f, (d) => d);
});

final adminServiceTemplatesProvider =
    FutureProvider.autoDispose<List<ServiceOfferingTemplate>>((ref) async {
  final res =
      await ref.watch(homeServiceRepositoryProvider).getAdminTemplates();
  return res.fold((f) => throw f, (d) => d);
});

/// Holds the service being edited so the form still opens in edit mode even if
/// router extras are dropped during a rebuild/redirect.
final editingHomeServiceProvider = StateProvider<HomeServiceProvider?>((ref) {
  return null;
});

final myHomeServicesProvider =
    FutureProvider.autoDispose<List<HomeServiceProvider>>((ref) async {
  final res = await ref.watch(homeServiceRepositoryProvider).getMyHomeServices(
        page: const PageRequest(page: 0, size: 50),
      );
  return res.fold((f) => throw f, (d) => d.items);
});

class HomeServiceFilter {
  const HomeServiceFilter(
      {this.categoryId, this.q, this.radiusKm, this.sort = 'nearest'});
  final String? categoryId;
  final String? q;
  final double? radiusKm;
  final String sort; // nearest | price_asc | price_desc

  HomeServiceFilter copyWith(
          {String? categoryId, String? q, double? radiusKm, String? sort}) =>
      HomeServiceFilter(
        categoryId: categoryId ?? this.categoryId,
        q: q ?? this.q,
        radiusKm: radiusKm ?? this.radiusKm,
        sort: sort ?? this.sort,
      );

  /// Explicitly supports clearing radius (set to null = no location barrier).
  HomeServiceFilter copyWithNullableRadius(
          {String? categoryId,
          String? q,
          double? radiusKm,
          bool clearRadius = false,
          String? sort}) =>
      HomeServiceFilter(
        categoryId: categoryId ?? this.categoryId,
        q: q ?? this.q,
        radiusKm: clearRadius ? null : (radiusKm ?? this.radiusKm),
        sort: sort ?? this.sort,
      );
}

final homeServiceFilterProvider = StateProvider.autoDispose
    .family<HomeServiceFilter, String?>((ref, initialCategoryId) {
  return HomeServiceFilter(categoryId: initialCategoryId);
});

final homeServiceDetailProvider = FutureProvider.autoDispose
    .family<HomeServiceProvider, String>((ref, id) async {
  final loc = ref.watch(homeLocationProvider);
  final res = await ref.watch(homeServiceRepositoryProvider).getHomeServiceById(
        id,
        latitude: loc.point?.latitude,
        longitude: loc.point?.longitude,
      );
  return res.fold((f) => throw f, (d) => d);
});

final homeServicesProvider = FutureProvider.autoDispose
    .family<List<HomeServiceProvider>, String?>((ref, initialCategoryId) async {
  final filter = ref.watch(homeServiceFilterProvider(initialCategoryId));
  final loc = ref.watch(homeLocationProvider);
  final res = await ref.watch(homeServiceRepositoryProvider).getHomeServices(
        categoryId: filter.categoryId,
        q: filter.q,
        latitude: loc.point?.latitude,
        longitude: loc.point?.longitude,
        radiusKm: filter.radiusKm,
        sort: filter.sort,
        page: const PageRequest(page: 0, size: 50),
      );
  return res.fold((f) => throw f, (p) => p.items);
});

// Admin
final adminServiceCategoriesProvider =
    FutureProvider<List<ServiceCategory>>((ref) async {
  final res =
      await ref.watch(homeServiceRepositoryProvider).getAdminCategories();
  return res.fold((f) => throw f, (d) => d);
});

final adminHomeServicesProvider =
    FutureProvider<List<HomeServiceProvider>>((ref) async {
  final res =
      await ref.watch(homeServiceRepositoryProvider).getAdminHomeServices(
            page: const PageRequest(page: 0, size: 100),
          );
  return res.fold((f) => throw f, (p) => p.items);
});

const _kHomeServiceSearchHistoryKey = 'home_service_search_history';
const _kHomeServiceSearchHistoryMax = 5;

class HomeServiceSearchHistoryController extends Notifier<List<String>> {
  @override
  List<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final stored =
        prefs.getStringList(_kHomeServiceSearchHistoryKey) ?? const <String>[];
    final recent = stored.take(_kHomeServiceSearchHistoryMax).toList();
    if (recent.length != stored.length) {
      prefs.setStringList(_kHomeServiceSearchHistoryKey, recent);
    }
    return recent;
  }

  Future<void> add(String term) async {
    final t = term.trim();
    if (t.isEmpty) return;
    final next = [
      t,
      ...state.where((e) => e.toLowerCase() != t.toLowerCase()),
    ].take(_kHomeServiceSearchHistoryMax).toList();
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_kHomeServiceSearchHistoryKey, next);
  }

  Future<void> remove(String term) async {
    final next = state.where((e) => e != term).toList();
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_kHomeServiceSearchHistoryKey, next);
  }

  Future<void> clear() async {
    state = const [];
    await ref.read(sharedPreferencesProvider).remove(_kHomeServiceSearchHistoryKey);
  }
}

final homeServiceSearchHistoryProvider =
    NotifierProvider<HomeServiceSearchHistoryController, List<String>>(
        HomeServiceSearchHistoryController.new);
