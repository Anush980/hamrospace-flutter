import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/listing/data/datasources/listing_metadata_remote_data_source.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';

class ListingMetadataRepository {
  const ListingMetadataRepository(this._remote);
  final ListingMetadataRemoteDataSource _remote;

  Future<Result<List<ListingTypeInfo>>> getListingTypes() =>
      guard(_remote.getListingTypes);
  Future<Result<ListingFormConfig>> getFormConfig(String listingTypeId) =>
      guard(() => _remote.getFormConfig(listingTypeId));

  Future<Result<PageResult<ListingTypeDefinition>>> getAdminListingTypes(
          {PageRequest page = const PageRequest()}) =>
      guard(() => _remote.getAdminListingTypes(page: page));
  Future<Result<ListingTypeDefinition>> createListingType(
          Map<String, dynamic> body) =>
      guard(() => _remote.createListingType(body));
  Future<Result<ListingTypeDefinition>> updateListingType(
          String id, Map<String, dynamic> body) =>
      guard(() => _remote.updateListingType(id, body));
  Future<Result<ListingTypeDefinition>> toggleListingTypeActive(String id) =>
      guard(() => _remote.toggleListingTypeActive(id));
  Future<Result<void>> disableListingType(String id) =>
      guard(() => _remote.disableListingType(id));

  Future<Result<PageResult<SpecificationDefinition>>> getAdminSpecifications(
          {PageRequest page = const PageRequest()}) =>
      guard(() => _remote.getAdminSpecifications(page: page));
  Future<Result<SpecificationDefinition>> createSpecification(
          Map<String, dynamic> body) =>
      guard(() => _remote.createSpecification(body));
  Future<Result<SpecificationDefinition>> updateSpecification(
          String id, Map<String, dynamic> body) =>
      guard(() => _remote.updateSpecification(id, body));
  Future<Result<SpecificationDefinition>> toggleSpecificationActive(String id) =>
      guard(() => _remote.toggleSpecificationActive(id));
  Future<Result<void>> disableSpecification(String id) =>
      guard(() => _remote.disableSpecification(id));

  Future<Result<List<ListingTypeSpecificationLink>>> getListingTypeSpecifications(
          String listingTypeId) =>
      guard(() => _remote.getListingTypeSpecifications(listingTypeId));
  Future<Result<ListingTypeSpecificationLink>> linkSpecification(
          String listingTypeId, Map<String, dynamic> body) =>
      guard(() => _remote.linkSpecification(listingTypeId, body));
  Future<Result<ListingTypeSpecificationLink>> updateSpecificationLink(
          String linkId, Map<String, dynamic> body) =>
      guard(() => _remote.updateSpecificationLink(linkId, body));
  Future<Result<void>> unlinkSpecification(String linkId) =>
      guard(() => _remote.unlinkSpecification(linkId));

  Future<Result<List<ListingTypeAmenityLink>>> getListingTypeAmenities(
          String listingTypeId) =>
      guard(() => _remote.getListingTypeAmenities(listingTypeId));
  Future<Result<ListingTypeAmenityLink>> linkAmenity(
          String listingTypeId, Map<String, dynamic> body) =>
      guard(() => _remote.linkAmenity(listingTypeId, body));
  Future<Result<ListingTypeAmenityLink>> updateAmenityLink(
          String linkId, Map<String, dynamic> body) =>
      guard(() => _remote.updateAmenityLink(linkId, body));
  Future<Result<void>> unlinkAmenity(String linkId) =>
      guard(() => _remote.unlinkAmenity(linkId));
}
