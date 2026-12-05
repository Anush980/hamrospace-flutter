import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote);
  final ProfileRemoteDataSource _remote;

  @override
  Future<Result<UserProfile>> getMyProfile() => guard(_remote.getMyProfile);

  @override
  Future<Result<UserProfileSummary>> getMySummary() => guard(_remote.getMySummary);

  @override
  Future<Result<UserProfile>> updateProfile(ProfileUpdateParams params) =>
      guard(() => _remote.updateProfile(params));

  @override
  Future<Result<UserProfile>> uploadProfileImage(String filePath) =>
      guard(() => _remote.uploadProfileImage(filePath));

  @override
  Future<Result<UserProfile>> removeProfileImage() => guard(_remote.removeProfileImage);
}
