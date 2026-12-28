import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/listing/data/datasources/listing_metadata_remote_data_source.dart';
import 'package:hamrospace/features/listing/data/repositories/listing_metadata_repository.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_metadata.dart';

final listingMetadataRepositoryProvider = Provider<ListingMetadataRepository>(
  (ref) => ListingMetadataRepository(
    ListingMetadataRemoteDataSource(ref.watch(apiClientProvider)),
  ),
);

/// Public listing types used by search, home tiles and the add/edit wizard.
/// Always backend-authoritative: empty/error states come directly from the API.
final listingTypesProvider = FutureProvider<List<ListingTypeInfo>>((ref) async {
  final res = await ref.watch(listingMetadataRepositoryProvider).getListingTypes();
  return res.fold((f) => throw f, (d) => d);
});

/// Full form bundle for the selected listing type (specs, amenities, booking
/// modes). Always fetched from the backend; no hardcoded/mock fallback.
final listingFormConfigProvider = FutureProvider.autoDispose
    .family<ListingFormConfig, String>((ref, listingTypeId) async {
  final res = await ref
      .watch(listingMetadataRepositoryProvider)
      .getFormConfig(listingTypeId);
  return res.fold((f) => throw f, (d) => d);
});

final adminListingTypesProvider =
    FutureProvider<List<ListingTypeDefinition>>((ref) async {
  final res = await ref
      .watch(listingMetadataRepositoryProvider)
      .getAdminListingTypes(page: const PageRequest(size: 50));
  return res.fold((f) => throw f, (p) => p.items);
});

final adminSpecificationsProvider =
    FutureProvider<List<SpecificationDefinition>>((ref) async {
  final res = await ref
      .watch(listingMetadataRepositoryProvider)
      .getAdminSpecifications(page: const PageRequest(size: 50));
  return res.fold((f) => throw f, (p) => p.items);
});

final adminListingTypeSpecificationsProvider =
    FutureProvider.family<List<ListingTypeSpecificationLink>, String>(
        (ref, listingTypeId) async {
  final res = await ref
      .watch(listingMetadataRepositoryProvider)
      .getListingTypeSpecifications(listingTypeId);
  return res.fold((f) => throw f, (links) => links);
});

final adminListingTypeAmenitiesProvider =
    FutureProvider.family<List<ListingTypeAmenityLink>, String>(
        (ref, listingTypeId) async {
  final res = await ref
      .watch(listingMetadataRepositoryProvider)
      .getListingTypeAmenities(listingTypeId);
  return res.fold((f) => throw f, (links) => links);
});

