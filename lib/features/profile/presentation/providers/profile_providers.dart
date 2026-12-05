import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:hamrospace/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/domain/repositories/profile_repository.dart';
import 'package:hamrospace/features/profile/domain/usecases/profile_usecases.dart';

final profileRemoteDataSourceProvider =
    Provider((ref) => ProfileRemoteDataSource(ref.watch(apiClientProvider), ref.watch(presignedUploaderProvider)));

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (AppConfig.useMockApi) return MockProfileRepository();
  return ProfileRepositoryImpl(ref.watch(profileRemoteDataSourceProvider));
});

final getMyProfileProvider = Provider((ref) => GetMyProfile(ref.watch(profileRepositoryProvider)));
final getMyProfileSummaryProvider =
    Provider((ref) => GetMyProfileSummary(ref.watch(profileRepositoryProvider)));
final updateProfileProvider = Provider((ref) => UpdateProfile(ref.watch(profileRepositoryProvider)));
final uploadProfileImageProvider =
    Provider((ref) => UploadProfileImage(ref.watch(profileRepositoryProvider)));
final removeProfileImageProvider =
    Provider((ref) => RemoveProfileImage(ref.watch(profileRepositoryProvider)));

/// Full profile for the Profile tab. Re-fetched with `ref.invalidate`.
final myProfileProvider = FutureProvider.autoDispose<UserProfile>((ref) async {
  final result = await ref.watch(getMyProfileProvider)();
  return result.fold((f) => throw f, (p) => p);
});
