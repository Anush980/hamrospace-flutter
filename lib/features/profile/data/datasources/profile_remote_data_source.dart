import 'dart:io';

import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/network/presigned_uploader.dart';
import 'package:hamrospace/core/utils/image_types.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/features/profile/data/models/user_profile_model.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';

class ProfileRemoteDataSource {
  const ProfileRemoteDataSource(this._api, this._uploader);
  final ApiClient _api;
  final PresignedUploader _uploader;

  Future<UserProfile> getMyProfile() =>
      _api.get(ApiEndpoints.profileMe, parse: UserProfileModel.fromJson);

  Future<UserProfileSummary> getMySummary() =>
      _api.get(ApiEndpoints.profileSummary, parse: UserProfileModel.summaryFromJson);

  Future<UserProfile> updateProfile(ProfileUpdateParams params) => _api.patch(
        ApiEndpoints.profileMe,
        body: UserProfileModel.updateToJson(params),
        parse: UserProfileModel.fromJson,
      );

  /// presign -> PUT to storage -> confirm (the confirm call returns the updated profile).
  Future<UserProfile> uploadProfileImage(String filePath) async {
    final type = imageContentType(filePath);
    if (type == null) {
      throw const ApiException(Failure(type: FailureType.validation, message: 'Only JPG, PNG or WEBP photos can be uploaded.'));
    }
    final presign = await _api.post<Json>(
      ApiEndpoints.profileImagePresign,
      body: {'fileName': fileNameOf(filePath), 'contentType': type, 'size': File(filePath).lengthSync()},
      parse: asJson,
    );
    await _uploader.put(url: '${presign['uploadUrl']}', path: filePath, contentType: type);
    return _api.post(
      ApiEndpoints.profileImageConfirm,
      body: {'objectKey': presign['objectKey']},
      parse: UserProfileModel.fromJson,
    );
  }

  Future<UserProfile> removeProfileImage() =>
      _api.delete(ApiEndpoints.profileImage, parse: UserProfileModel.fromJson);
}
