import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

/// Public listing type summary embedded in listing responses.
class ListingTypeInfo {
  const ListingTypeInfo({
    required this.id,
    required this.code,
    required this.name,
    this.icon,
    this.allowedPurposes = const [],
    this.allowedBookingModes = const [],
  });

  final String id;
  final String code;
  final String name;
  final String? icon;
  final List<ListingPurpose> allowedPurposes;
  final List<BookingMode> allowedBookingModes;

  bool get forRent => allowedPurposes.contains(ListingPurpose.forRent);
  bool get forSale => allowedPurposes.contains(ListingPurpose.forSale);
}

/// A specification value resolved for a listing (returned by listing APIs).
class ResolvedSpecification {
  const ResolvedSpecification({
    required this.code,
    required this.name,
    required this.value,
    this.icon,
    this.unit,
    this.highlight = false,
  });

  final String code;
  final String name;
  final Object? value;
  final String? icon;
  final String? unit;
  final bool highlight;

  String? get displayValue {
    final v = value;
    if (v == null) return null;
    if (v is num) {
      final text = v == v.roundToDouble() ? v.round().toString() : v.toString();
      return unit == null || unit!.isEmpty ? text : '$text $unit';
    }
    if (v is String) return v.trim().isEmpty ? null : v;
    return v.toString();
  }

  num? get numberValue {
    final v = value;
    if (v is num) return v;
    if (v == null) return null;
    return num.tryParse(v.toString());
  }
}

/// Specification definition used to build the dynamic listing form.
class FormSpecification {
  const FormSpecification({
    required this.id,
    required this.code,
    required this.name,
    required this.inputType,
    this.icon,
    this.unit,
    this.options = const [],
    this.required = false,
    this.highlight = false,
    this.displayOrder = 0,
  });

  final String id;
  final String code;
  final String name;
  final SpecInputType inputType;
  final String? icon;
  final String? unit;
  final List<String> options;
  final bool required;
  final bool highlight;
  final int displayOrder;
}

class ListingFormConfig {
  const ListingFormConfig({
    required this.listingType,
    required this.specifications,
    required this.amenities,
  });

  final ListingTypeInfo listingType;
  final List<FormSpecification> specifications;
  final List<String> amenities;
}

/// Admin metadata definition for a specification.
class SpecificationDefinition {
  const SpecificationDefinition({
    required this.id,
    required this.code,
    required this.name,
    required this.inputType,
    this.icon,
    this.unit,
    this.options = const [],
    this.active = true,
  });

  final String id;
  final String code;
  final String name;
  final SpecInputType inputType;
  final String? icon;
  final String? unit;
  final List<String> options;
  final bool active;
}

class ListingTypeDefinition {
  const ListingTypeDefinition({
    required this.id,
    required this.code,
    required this.name,
    this.icon,
    this.allowedPurposes = const [],
    this.allowedBookingModes = const [],
    this.active = true,
  });

  final String id;
  final String code;
  final String name;
  final String? icon;
  final List<ListingPurpose> allowedPurposes;
  final List<BookingMode> allowedBookingModes;
  final bool active;

  ListingTypeInfo toInfo() => ListingTypeInfo(
        id: id,
        code: code,
        name: name,
        icon: icon,
        allowedPurposes: allowedPurposes,
        allowedBookingModes: allowedBookingModes,
      );
}

class ListingTypeSpecificationLink {
  const ListingTypeSpecificationLink({
    required this.id,
    required this.listingTypeId,
    required this.specificationId,
    this.specificationCode,
    this.specificationName,
    this.required = false,
    this.highlight = false,
    this.displayOrder = 0,
  });

  final String id;
  final String listingTypeId;
  final String specificationId;
  final String? specificationCode;
  final String? specificationName;
  final bool required;
  final bool highlight;
  final int displayOrder;
}

class ListingTypeAmenityLink {
  const ListingTypeAmenityLink({
    required this.id,
    required this.listingTypeId,
    required this.amenityId,
    this.amenityName,
    this.displayOrder = 0,
  });

  final String id;
  final String listingTypeId;
  final String amenityId;
  final String? amenityName;
  final int displayOrder;
}
