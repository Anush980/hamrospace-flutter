import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';

/// Saved (bookmarked) listings for the signed-in user.
abstract interface class SavedRepository {
  Future<Result<PageResult<ListingSummary>>> getSaved(PageRequest page);

  /// Lightweight set used by bookmark buttons across the app.
  Future<Result<List<String>>> getSavedIds();

  Future<Result<void>> add(String listingId);

  Future<Result<void>> remove(String listingId);
}
