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
      whatsappNumber: j['whatsappNumber'] as String?,
      payoutKhaltiNumber: j['payoutKhaltiNumber'] as String?,
      payoutAccountDetails: j['payoutAccountDetails'] as String?,
      addressType: enumFromApiOrNull(AddressType.values, j['addressType']),
      address: j['address'] as String?,
      profileImageUrl: j['profileImageUrl'] as String?,
      bio: j['bio'] as String?,
      subscriptionType:
          enumFromApiOrNull(SubscriptionType.values, j['subscriptionType']),
      uiTheme: enumFromApiOrNull(UiTheme.values, j['uiTheme']),
      isEmailVerified:
          j['isEmailVerified'] == true || j['emailVerified'] == true,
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
      uiTheme: enumFromApiOrNull(UiTheme.values, j['uiTheme']),
    );
  }

  static Map<String, dynamic> updateToJson(ProfileUpdateParams p) => cleanBody({
        'fullName': p.fullName,
        'phoneNumber': p.phoneNumber,
        'whatsappNumber': p.whatsappNumber,
        'payoutKhaltiNumber': p.payoutKhaltiNumber,
        'payoutAccountDetails': p.payoutAccountDetails,
        'addressType': p.addressType == null ? null : enumToApi(p.addressType!),
        'address': p.address,
        'profileImageUrl': p.profileImageUrl,
        'bio': p.bio,
        'uiTheme': p.uiTheme == null ? null : enumToApi(p.uiTheme!),
      });
}
