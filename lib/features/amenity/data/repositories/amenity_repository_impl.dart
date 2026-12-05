import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/amenity/data/datasources/amenity_remote_data_source.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/amenity/domain/repositories/amenity_repository.dart';

class AmenityRepositoryImpl implements AmenityRepository {
  const AmenityRepositoryImpl(this._remote);
  final AmenityRemoteDataSource _remote;

  @override
  Future<Result<PageResult<Amenity>>> getAmenities(AmenityFilter filter, PageRequest page) =>
      guard(() => _remote.getAmenities(filter, page));
}
