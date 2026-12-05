import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';

abstract interface class AmenityRepository {
  Future<Result<PageResult<Amenity>>> getAmenities(AmenityFilter filter, PageRequest page);
}
