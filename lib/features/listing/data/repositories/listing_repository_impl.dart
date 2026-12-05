import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/data/datasources/listing_remote_data_source.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/repositories/listing_repository.dart';

class ListingRepositoryImpl implements ListingRepository {
  const ListingRepositoryImpl(this._remote);
  final ListingRemoteDataSource _remote;

  @override
  Future<Result<PageResult<ListingSummary>>> search(
          ListingFilter filter, PageRequest page) =>
      guard(() => _remote.search(filter, page));

  @override
  Future<Result<PageResult<ListingSummary>>> myListings(
          ListingFilter filter, PageRequest page) =>
      guard(() => _remote.myListings(filter, page));

  @override
  Future<Result<ListingDetail>> getById(String id) =>
      guard(() => _remote.getById(id));

  @override
  Future<Result<ListingDetail>> create(ListingCreateParams params) =>
      guard(() => _remote.create(params));

  @override
  Future<Result<ListingDetail>> update(String id, ListingUpdateParams params) =>
      guard(() => _remote.update(id, params));

  @override
  Future<Result<void>> delete(String id) => guard(() => _remote.delete(id));

  @override
  Future<Result<ListingSummary>> toggleActive(String id) =>
      guard(() => _remote.toggleActive(id));

  @override
  Future<Result<ListingDetail>> resubmit(String id) =>
      guard(() => _remote.resubmit(id));

  @override
  Future<Result<List<ListingImage>>> uploadImages(
          String listingId, List<String> filePaths) =>
      guard(() => _remote.uploadImages(listingId, filePaths));

  @override
  Future<Result<List<String>>> uploadImageFiles(
          String listingId, List<String> filePaths) =>
      guard(() => _remote.uploadImageFiles(listingId, filePaths));

  @override
  Future<Result<List<ListingImage>>> syncImages(
          String listingId, List<String> objectKeys) =>
      guard(() => _remote.syncImages(listingId, objectKeys));
}
