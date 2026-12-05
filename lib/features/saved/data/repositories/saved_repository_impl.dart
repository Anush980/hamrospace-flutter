import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/saved/data/datasources/saved_remote_data_source.dart';
import 'package:hamrospace/features/saved/domain/repositories/saved_repository.dart';

class SavedRepositoryImpl implements SavedRepository {
  const SavedRepositoryImpl(this._remote);
  final SavedRemoteDataSource _remote;

  @override
  Future<Result<PageResult<ListingSummary>>> getSaved(PageRequest page) =>
      guard(() => _remote.getSaved(page));

  @override
  Future<Result<List<String>>> getSavedIds() => guard(_remote.getSavedIds);

  @override
  Future<Result<void>> add(String listingId) =>
      guard(() => _remote.add(listingId));

  @override
  Future<Result<void>> remove(String listingId) =>
      guard(() => _remote.remove(listingId));
}
