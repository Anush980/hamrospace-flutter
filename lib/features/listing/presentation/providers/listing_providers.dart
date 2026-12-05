import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/pagination/paged_notifier.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/listing/data/datasources/listing_remote_data_source.dart';
import 'package:hamrospace/features/listing/data/repositories/listing_repository_impl.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/repositories/listing_repository.dart';
import 'package:hamrospace/features/listing/domain/usecases/listing_usecases.dart';

final listingRepositoryProvider = Provider<ListingRepository>((ref) {
  if (AppConfig.useMockApi) return MockListingRepository();
  return ListingRepositoryImpl(ListingRemoteDataSource(
      ref.watch(apiClientProvider), ref.watch(presignedUploaderProvider)));
});

final searchListingsProvider =
    Provider((ref) => SearchListings(ref.watch(listingRepositoryProvider)));
final getMyListingsProvider =
    Provider((ref) => GetMyListings(ref.watch(listingRepositoryProvider)));
final getListingDetailProvider =
    Provider((ref) => GetListingDetail(ref.watch(listingRepositoryProvider)));
final createListingProvider =
    Provider((ref) => CreateListing(ref.watch(listingRepositoryProvider)));
final updateListingProvider =
    Provider((ref) => UpdateListing(ref.watch(listingRepositoryProvider)));
final deleteListingProvider =
    Provider((ref) => DeleteListing(ref.watch(listingRepositoryProvider)));
final toggleListingActiveProvider = Provider(
    (ref) => ToggleListingActive(ref.watch(listingRepositoryProvider)));
final uploadListingImagesProvider = Provider(
    (ref) => UploadListingImages(ref.watch(listingRepositoryProvider)));
final uploadListingImageFilesProvider = Provider(
    (ref) => UploadListingImageFiles(ref.watch(listingRepositoryProvider)));
final syncListingImagesProvider =
    Provider((ref) => SyncListingImages(ref.watch(listingRepositoryProvider)));
final resubmitListingProvider =
    Provider((ref) => ResubmitListing(ref.watch(listingRepositoryProvider)));

/// Host tab: listings owned by the logged-in user. Resets when the user changes.
class MyListingsNotifier extends PagedNotifier<ListingSummary> {
  @override
  PagedState<ListingSummary> build() {
    ref.watch(currentUserKeyProvider);
    return super.build();
  }

  @override
  Future<Result<PageResult<ListingSummary>>> fetchPage(int page) =>
      ref.read(getMyListingsProvider)(
        page: PageRequest(page: page, size: AppConfig.defaultPageSize),
      );
}

final myListingsProvider =
    NotifierProvider<MyListingsNotifier, PagedState<ListingSummary>>(
        MyListingsNotifier.new);

/// Public listing detail (`GET /v1/listings/{id}`).
final listingDetailProvider =
    FutureProvider.autoDispose.family<ListingDetail, String>((ref, id) async {
  final result = await ref.watch(getListingDetailProvider)(id);
  return result.fold((f) => throw f, (d) => d);
});
