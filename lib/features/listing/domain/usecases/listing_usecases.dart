import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/repositories/listing_repository.dart';

class SearchListings {
  const SearchListings(this._repo);
  final ListingRepository _repo;
  Future<Result<PageResult<ListingSummary>>> call(
          {ListingFilter filter = ListingFilter.empty,
          PageRequest page = const PageRequest()}) =>
      _repo.search(filter, page);
}

class GetMyListings {
  const GetMyListings(this._repo);
  final ListingRepository _repo;
  Future<Result<PageResult<ListingSummary>>> call(
          {ListingFilter filter = ListingFilter.empty,
          PageRequest page = const PageRequest()}) =>
      _repo.myListings(filter, page);
}

class GetListingDetail {
  const GetListingDetail(this._repo);
  final ListingRepository _repo;
  Future<Result<ListingDetail>> call(String id) => _repo.getById(id);
}

class CreateListing {
  const CreateListing(this._repo);
  final ListingRepository _repo;
  Future<Result<ListingDetail>> call(ListingCreateParams params) =>
      _repo.create(params);
}

class UpdateListing {
  const UpdateListing(this._repo);
  final ListingRepository _repo;
  Future<Result<ListingDetail>> call(String id, ListingUpdateParams params) =>
      _repo.update(id, params);
}

class DeleteListing {
  const DeleteListing(this._repo);
  final ListingRepository _repo;
  Future<Result<void>> call(String id) => _repo.delete(id);
}

class ToggleListingActive {
  const ToggleListingActive(this._repo);
  final ListingRepository _repo;
  Future<Result<ListingSummary>> call(String id) => _repo.toggleActive(id);
}

class ResubmitListing {
  const ResubmitListing(this._repo);
  final ListingRepository _repo;
  Future<Result<ListingDetail>> call(String id) => _repo.resubmit(id);
}

class UploadListingImages {
  const UploadListingImages(this._repo);
  final ListingRepository _repo;
  Future<Result<List<ListingImage>>> call(
          String listingId, List<String> filePaths) =>
      _repo.uploadImages(listingId, filePaths);
}

class UploadListingImageFiles {
  const UploadListingImageFiles(this._repo);
  final ListingRepository _repo;
  Future<Result<List<String>>> call(String listingId, List<String> filePaths) =>
      _repo.uploadImageFiles(listingId, filePaths);
}

class SyncListingImages {
  const SyncListingImages(this._repo);
  final ListingRepository _repo;
  Future<Result<List<ListingImage>>> call(
          String listingId, List<String> objectKeys) =>
      _repo.syncImages(listingId, objectKeys);
}
