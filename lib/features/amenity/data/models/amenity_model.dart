import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';

class AmenityModel {
  const AmenityModel._();

  static Amenity fromJson(Json j) => Amenity(
        id: '${j['id']}',
        name: '${j['name'] ?? ''}',
        description: j['description'] as String?,
        iconUrl: j['iconUrl'] as String?,
        featured: j['featured'] == true,
        active: j['active'] != false,
      );

  static Map<String, dynamic> filterToQuery(AmenityFilter f) => cleanQuery({
        'search': f.search,
        'isFeatured': f.isFeatured,
        'isActive': f.isActive,
      });
}
