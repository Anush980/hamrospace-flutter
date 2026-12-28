import 'package:hamrospace/core/utils/enum_codec.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';

class ListingMetadataModel {
  const ListingMetadataModel._();

  static List<ListingPurpose> purposes(Object? raw) =>
      asStringList(raw)
          .map((s) => enumFromApi(ListingPurpose.values, s,
              fallback: ListingPurpose.forRent))
          .toList();

  static List<BookingMode> bookingModes(Object? raw) =>
      asStringList(raw)
          .map((s) => enumFromApi(BookingMode.values, s, fallback: BookingMode.request))
          .toList();

  static ListingTypeInfo typeInfo(Object? raw) {
    final j = raw is Map ? asJson(raw) : <String, dynamic>{};
    return ListingTypeInfo(
      id: '${j['id'] ?? ''}',
      code: '${j['code'] ?? ''}',
      name: '${j['name'] ?? ''}',
      icon: j['icon'] as String?,
      allowedPurposes: purposes(j['allowedPurposes']),
      allowedBookingModes: bookingModes(j['allowedBookingModes']),
    );
  }

  static ResolvedSpecification resolvedSpecification(Json j) =>
      ResolvedSpecification(
        code: '${j['code'] ?? ''}',
        name: '${j['name'] ?? ''}',
        icon: j['icon'] as String?,
        value: j['value'],
        unit: j['unit'] as String?,
        highlight: j['highlight'] == true,
      );

  static List<ResolvedSpecification> resolvedSpecifications(Object? raw) =>
      asList(raw, (e) => resolvedSpecification(asJson(e)));

  static FormSpecification formSpecification(Json j) => FormSpecification(
        id: '${j['id'] ?? ''}',
        code: '${j['code'] ?? ''}',
        name: '${j['name'] ?? ''}',
        icon: j['icon'] as String?,
        inputType: enumFromApi(SpecInputType.values, j['inputType'],
            fallback: SpecInputType.text),
        unit: j['unit'] as String?,
        options: asStringList(j['options']),
        required: j['required'] == true,
        highlight: j['highlight'] == true,
        displayOrder: asInt(j['displayOrder']) ?? 0,
      );

  static ListingFormConfig formConfig(Json j) => ListingFormConfig(
        listingType: typeInfo(j['listingType']),
        specifications: asList(j['specifications'], (e) => formSpecification(asJson(e)))
          ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder)),
        amenities: asList(j['amenities'], (e) => '${asJson(e)['id']}'),
      );

  static SpecificationDefinition specification(Json j) => SpecificationDefinition(
        id: '${j['id'] ?? ''}',
        code: '${j['code'] ?? ''}',
        name: '${j['name'] ?? ''}',
        icon: j['icon'] as String?,
        inputType: enumFromApi(SpecInputType.values, j['inputType'],
            fallback: SpecInputType.text),
        unit: j['unit'] as String?,
        options: asStringList(j['options']),
        active: j['active'] != false,
      );

  static ListingTypeDefinition listingType(Json j) => ListingTypeDefinition(
        id: '${j['id'] ?? ''}',
        code: '${j['code'] ?? ''}',
        name: '${j['name'] ?? ''}',
        icon: j['icon'] as String?,
        allowedPurposes: purposes(j['allowedPurposes']),
        allowedBookingModes: bookingModes(j['allowedBookingModes']),
        active: j['active'] != false,
      );

  static ListingTypeSpecificationLink specLink(Json j) =>
      ListingTypeSpecificationLink(
        id: '${j['id'] ?? ''}',
        listingTypeId: '${j['listingTypeId'] ?? ''}',
        specificationId: '${j['specificationId'] ?? ''}',
        specificationCode: j['specificationCode'] as String?,
        specificationName: j['specificationName'] as String?,
        required: j['required'] == true,
        highlight: j['highlight'] == true,
        displayOrder: asInt(j['displayOrder']) ?? 0,
      );

  static ListingTypeAmenityLink amenityLink(Json j) =>
      ListingTypeAmenityLink(
        id: '${j['id'] ?? ''}',
        listingTypeId: '${j['listingTypeId'] ?? ''}',
        amenityId: '${j['amenityId'] ?? ''}',
        amenityName: j['amenityName'] as String?,
        displayOrder: asInt(j['displayOrder']) ?? 0,
      );

  static Map<String, dynamic> listingTypeBody({
    required String code,
    required String name,
    String? icon,
    required List<ListingPurpose> allowedPurposes,
    bool? active,
  }) =>
      <String, dynamic>{
        'code': code,
        'name': name,
        if (icon != null && icon.trim().isNotEmpty) 'icon': icon.trim(),
        'allowedPurposes': allowedPurposes.map(enumToApi).toList(),
        if (active != null) 'active': active,
      };

  static Map<String, dynamic> specificationBody({
    required String code,
    required String name,
    required SpecInputType inputType,
    String? icon,
    String? unit,
    List<String> options = const [],
    bool? active,
  }) =>
      <String, dynamic>{
        'code': code,
        'name': name,
        'inputType': enumToApi(inputType),
        if (icon != null && icon.trim().isNotEmpty) 'icon': icon.trim(),
        if (unit != null && unit.trim().isNotEmpty) 'unit': unit.trim(),
        if (options.isNotEmpty) 'options': options,
        if (active != null) 'active': active,
      };

  static Map<String, dynamic> specLinkBody({
    required String listingTypeId,
    required String specificationId,
    bool required = false,
    bool highlight = false,
    int displayOrder = 0,
  }) =>
      <String, dynamic>{
        'listingTypeId': listingTypeId,
        'specificationId': specificationId,
        'required': required,
        'highlight': highlight,
        'displayOrder': displayOrder,
      };

  static Map<String, dynamic> amenityLinkBody({
    required String listingTypeId,
    required String amenityId,
    int displayOrder = 0,
  }) =>
      <String, dynamic>{
        'listingTypeId': listingTypeId,
        'amenityId': amenityId,
        'displayOrder': displayOrder,
      };
}
