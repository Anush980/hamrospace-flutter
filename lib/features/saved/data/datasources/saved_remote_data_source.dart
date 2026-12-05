import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/listing/data/models/listing_model.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';

class SavedRemoteDataSource {
  const SavedRemoteDataSource(this._api);
  final ApiClient _api;

  Future<PageResult<ListingSummary>> getSaved(PageRequest page) => _api.get(
        ApiEndpoints.bookmarks,
        query: page.toQuery(),
        parse: (d) => PageResult.fromJson(d, ListingModel.summaryFromJson),
      );

  Future<List<String>> getSavedIds() => _api.get(
        ApiEndpoints.bookmarkIds,
        parse: (d) => d is List ? d.map((e) => '$e').toList() : const [],
      );

  Future<void> add(String listingId) => _api.post(
        ApiEndpoints.bookmark(listingId),
        parse: ignoreData,
      );

  Future<void> remove(String listingId) => _api.delete(
        ApiEndpoints.bookmark(listingId),
        parse: ignoreData,
      );
}
