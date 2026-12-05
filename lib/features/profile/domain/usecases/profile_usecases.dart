import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/domain/repositories/profile_repository.dart';

class GetMyProfile {
  const GetMyProfile(this._repo);
  final ProfileRepository _repo;
  Future<Result<UserProfile>> call() => _repo.getMyProfile();
}

class GetMyProfileSummary {
  const GetMyProfileSummary(this._repo);
  final ProfileRepository _repo;
  Future<Result<UserProfileSummary>> call() => _repo.getMySummary();
}

class UpdateProfile {
  const UpdateProfile(this._repo);
  final ProfileRepository _repo;
  Future<Result<UserProfile>> call(ProfileUpdateParams params) => _repo.updateProfile(params);
}

class UploadProfileImage {
  const UploadProfileImage(this._repo);
  final ProfileRepository _repo;
  Future<Result<UserProfile>> call(String filePath) => _repo.uploadProfileImage(filePath);
}

class RemoveProfileImage {
  const RemoveProfileImage(this._repo);
  final ProfileRepository _repo;
  Future<Result<UserProfile>> call() => _repo.removeProfileImage();
}
