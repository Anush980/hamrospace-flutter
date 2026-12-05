import 'package:hamrospace/core/utils/enum_codec.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';

class UserProfileModel {
  const UserProfileModel._();

  static UserProfile fromJson(Object? raw) {
    final j = asJson(raw);
    return UserProfile(
      userId: '${j['userId']}',
      email: '${j['email'] ?? ''}',
      role: enumFromApi(UserRole.values, j['role'], fallback: UserRole.user),
      fullName: j['fullName'] as String?,
      phoneNumber: j['phoneNumber'] as String?,
      addressType: enumFromApiOrNull(AddressType.values, j['addressType']),
      address: j['address'] as String?,
      profileImageUrl: j['profileImageUrl'] as String?,
      bio: j['bio'] as String?,
      preferredLanguage: enumFromApiOrNull(AppLanguage.values, j['preferredLanguage']),
      subscriptionType: enumFromApiOrNull(SubscriptionType.values, j['subscriptionType']),
      uiTheme: enumFromApiOrNull(UiTheme.values, j['uiTheme']),
      isEmailVerified: j['isEmailVerified'] == true || j['emailVerified'] == true,
      createdAt: asDate(j['createdAt']),
      updatedAt: asDate(j['updatedAt']),
    );
  }

  static UserProfileSummary summaryFromJson(Object? raw) {
    final j = asJson(raw);
    return UserProfileSummary(
      userId: '${j['userId']}',
      email: '${j['email'] ?? ''}',
      role: enumFromApi(UserRole.values, j['role'], fallback: UserRole.user),
      fullName: j['fullName'] as String?,
      profileImageUrl: j['profileImageUrl'] as String?,
      preferredLanguage: enumFromApiOrNull(AppLanguage.values, j['preferredLanguage']),
      uiTheme: enumFromApiOrNull(UiTheme.values, j['uiTheme']),
    );
  }

  static Map<String, dynamic> updateToJson(ProfileUpdateParams p) => cleanBody({
        'fullName': p.fullName,
        'phoneNumber': p.phoneNumber,
        'addressType': p.addressType == null ? null : enumToApi(p.addressType!),
        'address': p.address,
        'profileImageUrl': p.profileImageUrl,
        'bio': p.bio,
        'preferredLanguage': p.preferredLanguage == null ? null : enumToApi(p.preferredLanguage!),
        'uiTheme': p.uiTheme == null ? null : enumToApi(p.uiTheme!),
      });
}
