import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/pagination/paged_notifier.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/saved/data/datasources/saved_remote_data_source.dart';
import 'package:hamrospace/features/saved/data/repositories/saved_repository_impl.dart';
import 'package:hamrospace/features/saved/domain/repositories/saved_repository.dart';

final savedRepositoryProvider = Provider<SavedRepository>((ref) {
  if (AppConfig.useMockApi) return MockSavedRepository();
  return SavedRepositoryImpl(
    SavedRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

/// IDs of the signed-in user's saved listings, used by bookmark buttons.
class SavedListingsController extends Notifier<List<String>> {
  int _generation = 0;

  @override
  List<String> build() {
    final user = ref.watch(currentUserKeyProvider);
    if (user == null) return const [];

    Future.microtask(_load);
    return const [];
  }

  Future<void> _load() async {
    final gen = ++_generation;
    final user = ref.read(currentUserKeyProvider);
    final result = await ref.read(savedRepositoryProvider).getSavedIds();
    if (gen != _generation || ref.read(currentUserKeyProvider) != user) return;
    state = result.fold((_) => state, (ids) => ids);
  }

  /// Returns a failure when the toggle could not be saved.
  Future<Failure?> toggle(String listingId) async {
    if (ref.read(currentUserKeyProvider) == null) {
      return const Failure(
        type: FailureType.unauthorized,
        message: 'Sign in to save places.',
      );
    }

    final wasSaved = state.contains(listingId);
    final previous = [...state];
    state = wasSaved
        ? state.where((id) => id != listingId).toList()
        : [listingId, ...state];

    final repository = ref.read(savedRepositoryProvider);
    final result = wasSaved
        ? await repository.remove(listingId)
        : await repository.add(listingId);

    return result.fold(
      (failure) {
        state = previous;
        return failure;
      },
      (_) {
        // Keep the saved tab in sync when the user removes a card there.
        if (ref.exists(savedFeedProvider)) {
          ref.read(savedFeedProvider.notifier).refresh();
        }
        return null;
      },
    );
  }
}

final savedListingsProvider =
    NotifierProvider<SavedListingsController, List<String>>(
        SavedListingsController.new);

/// Backend-backed saved listings page.
class SavedFeedNotifier extends PagedNotifier<ListingSummary> {
  @override
  PagedState<ListingSummary> build() {
    final user = ref.watch(currentUserKeyProvider);
    if (user == null) return const PagedState();
    return super.build();
  }

  @override
  Future<Result<PageResult<ListingSummary>>> fetchPage(int page) =>
      ref.read(savedRepositoryProvider).getSaved(
            PageRequest(page: page, size: AppConfig.defaultPageSize),
          );
}

final savedFeedProvider =
    NotifierProvider<SavedFeedNotifier, PagedState<ListingSummary>>(
        SavedFeedNotifier.new);
