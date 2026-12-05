import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/amenity/data/models/amenity_model.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';

class AmenityRemoteDataSource {
  const AmenityRemoteDataSource(this._api);
  final ApiClient _api;

  Future<PageResult<Amenity>> getAmenities(AmenityFilter filter, PageRequest page) => _api.get(
        ApiEndpoints.amenities,
        query: {...AmenityModel.filterToQuery(filter), ...page.toQuery()},
        parse: (d) => PageResult.fromJson(d, AmenityModel.fromJson),
      );
}
