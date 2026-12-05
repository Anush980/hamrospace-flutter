import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';

abstract interface class ListingRepository {
  Future<Result<PageResult<ListingSummary>>> search(
      ListingFilter filter, PageRequest page);
  Future<Result<PageResult<ListingSummary>>> myListings(
      ListingFilter filter, PageRequest page);
  Future<Result<ListingDetail>> getById(String id);
  Future<Result<ListingDetail>> create(ListingCreateParams params);
  Future<Result<ListingDetail>> update(String id, ListingUpdateParams params);
  Future<Result<void>> delete(String id);
  Future<Result<ListingSummary>> toggleActive(String id);
  Future<Result<ListingDetail>> resubmit(String id);

  /// Presign -> upload to storage -> sync. [filePaths] order becomes the display order (first = cover).
  Future<Result<List<ListingImage>>> uploadImages(
      String listingId, List<String> filePaths);

  /// Presign -> upload to storage only. Returns the new storage keys in [filePaths] order.
  Future<Result<List<String>>> uploadImageFiles(
      String listingId, List<String> filePaths);

  /// Replaces the gallery with [objectKeys] in order (first = cover).
  Future<Result<List<ListingImage>>> syncImages(
      String listingId, List<String> objectKeys);
}
