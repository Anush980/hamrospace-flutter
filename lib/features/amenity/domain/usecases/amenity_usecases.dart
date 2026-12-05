import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/amenity/domain/repositories/amenity_repository.dart';

class GetAmenities {
  const GetAmenities(this._repo);
  final AmenityRepository _repo;
  Future<Result<PageResult<Amenity>>> call(
          {AmenityFilter filter = const AmenityFilter(),
          PageRequest page = const PageRequest(size: 50)}) =>
      _repo.getAmenities(filter, page);
}
