import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/listing/data/models/listing_metadata_model.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';

class ListingMetadataRemoteDataSource {
  const ListingMetadataRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<ListingTypeInfo>> getListingTypes() => _api.get(
        ApiEndpoints.listingTypes,
        auth: false,
        parse: (d) =>
            asList(d, (e) => ListingMetadataModel.typeInfo(asJson(e))),
      );

  Future<ListingFormConfig> getFormConfig(String listingTypeId) => _api.get(
        ApiEndpoints.listingFormConfig(listingTypeId),
        auth: false,
        parse: (d) => ListingMetadataModel.formConfig(asJson(d)),
      );

  // ── Admin ──────────────────────────────────────────────────────────────────

  Future<PageResult<ListingTypeDefinition>> getAdminListingTypes(
          {PageRequest page = const PageRequest()}) =>
      _api.get(
        ApiEndpoints.adminListingTypes,
        query: page.toQuery(),
        parse: (d) => PageResult.fromJson(
            d, ListingMetadataModel.listingType),
      );

  Future<ListingTypeDefinition> createListingType(
          Map<String, dynamic> body) =>
      _api.post(
        ApiEndpoints.adminListingTypes,
        body: body,
        parse: (d) => ListingMetadataModel.listingType(asJson(d)),
      );

  Future<ListingTypeDefinition> updateListingType(
          String id, Map<String, dynamic> body) =>
      _api.patch(
        ApiEndpoints.adminListingType(id),
        body: body,
        parse: (d) => ListingMetadataModel.listingType(asJson(d)),
      );

  Future<ListingTypeDefinition> toggleListingTypeActive(String id) => _api.patch(
        ApiEndpoints.adminListingTypeToggleActive(id),
        parse: (d) => ListingMetadataModel.listingType(asJson(d)),
      );

  Future<void> disableListingType(String id) => _api.delete(
        ApiEndpoints.adminListingType(id),
        parse: ignoreData,
      );

  Future<PageResult<SpecificationDefinition>> getAdminSpecifications(
          {PageRequest page = const PageRequest()}) =>
      _api.get(
        ApiEndpoints.adminSpecifications,
        query: page.toQuery(),
        parse: (d) => PageResult.fromJson(
            d, ListingMetadataModel.specification),
      );

  Future<SpecificationDefinition> createSpecification(
          Map<String, dynamic> body) =>
      _api.post(
        ApiEndpoints.adminSpecifications,
        body: body,
        parse: (d) => ListingMetadataModel.specification(asJson(d)),
      );

  Future<SpecificationDefinition> updateSpecification(
          String id, Map<String, dynamic> body) =>
      _api.patch(
        ApiEndpoints.adminSpecification(id),
        body: body,
        parse: (d) => ListingMetadataModel.specification(asJson(d)),
      );

  Future<SpecificationDefinition> toggleSpecificationActive(String id) =>
      _api.patch(
        ApiEndpoints.adminSpecificationToggleActive(id),
        parse: (d) => ListingMetadataModel.specification(asJson(d)),
      );

  Future<void> disableSpecification(String id) => _api.delete(
        ApiEndpoints.adminSpecification(id),
        parse: ignoreData,
      );

  Future<List<ListingTypeSpecificationLink>> getListingTypeSpecifications(
          String listingTypeId) =>
      _api.get(
        ApiEndpoints.adminListingTypeSpecifications(listingTypeId),
        parse: (d) =>
            asList(d, (e) => ListingMetadataModel.specLink(asJson(e))),
      );

  Future<ListingTypeSpecificationLink> linkSpecification(
          String listingTypeId, Map<String, dynamic> body) =>
      _api.post(
        ApiEndpoints.adminListingTypeSpecifications(listingTypeId),
        body: body,
        parse: (d) => ListingMetadataModel.specLink(asJson(d)),
      );

  Future<ListingTypeSpecificationLink> updateSpecificationLink(
          String linkId, Map<String, dynamic> body) =>
      _api.patch(
        ApiEndpoints.adminSpecificationLink(linkId),
        body: body,
        parse: (d) => ListingMetadataModel.specLink(asJson(d)),
      );

  Future<void> unlinkSpecification(String linkId) => _api.delete(
        ApiEndpoints.adminSpecificationLink(linkId),
        parse: ignoreData,
      );

  Future<List<ListingTypeAmenityLink>> getListingTypeAmenities(
          String listingTypeId) =>
      _api.get(
        ApiEndpoints.adminListingTypeAmenities(listingTypeId),
        parse: (d) =>
            asList(d, (e) => ListingMetadataModel.amenityLink(asJson(e))),
      );

  Future<ListingTypeAmenityLink> linkAmenity(
          String listingTypeId, Map<String, dynamic> body) =>
      _api.post(
        ApiEndpoints.adminListingTypeAmenities(listingTypeId),
        body: body,
        parse: (d) => ListingMetadataModel.amenityLink(asJson(d)),
      );

  Future<ListingTypeAmenityLink> updateAmenityLink(
          String linkId, Map<String, dynamic> body) =>
      _api.patch(
        ApiEndpoints.adminAmenityLink(linkId),
        body: body,
        parse: (d) => ListingMetadataModel.amenityLink(asJson(d)),
      );

  Future<void> unlinkAmenity(String linkId) => _api.delete(
        ApiEndpoints.adminAmenityLink(linkId),
        parse: ignoreData,
      );
}
