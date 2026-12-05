import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/features/amenity/data/datasources/amenity_remote_data_source.dart';
import 'package:hamrospace/features/amenity/data/repositories/amenity_repository_impl.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/amenity/domain/repositories/amenity_repository.dart';
import 'package:hamrospace/features/amenity/domain/usecases/amenity_usecases.dart';

final amenityRepositoryProvider = Provider<AmenityRepository>((ref) {
  if (AppConfig.useMockApi) return MockAmenityRepository();
  return AmenityRepositoryImpl(AmenityRemoteDataSource(ref.watch(apiClientProvider)));
});

final getAmenitiesProvider = Provider((ref) => GetAmenities(ref.watch(amenityRepositoryProvider)));

/// Active amenities for pickers (first 50).
final amenitiesProvider = FutureProvider.autoDispose<List<Amenity>>((ref) async {
  final result = await ref.watch(getAmenitiesProvider)(filter: const AmenityFilter(isActive: true));
  return result.fold((f) => throw f, (p) => p.items);
});
