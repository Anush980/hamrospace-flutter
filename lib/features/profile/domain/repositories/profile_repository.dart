import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';

abstract interface class ProfileRepository {
  Future<Result<UserProfile>> getMyProfile();
  Future<Result<UserProfileSummary>> getMySummary();
  Future<Result<UserProfile>> updateProfile(ProfileUpdateParams params);
  Future<Result<UserProfile>> uploadProfileImage(String filePath);
  Future<Result<UserProfile>> removeProfileImage();
}
