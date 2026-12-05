import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';

class UserProfile {
  const UserProfile({
    required this.userId,
    required this.email,
    required this.role,
    this.fullName,
    this.phoneNumber,
    this.addressType,
    this.address,
    this.profileImageUrl,
    this.bio,
    this.preferredLanguage,
    this.subscriptionType,
    this.uiTheme,
    this.isEmailVerified = false,
    this.createdAt,
    this.updatedAt,
  });

  final String userId;
  final String email;
  final UserRole role;
  final String? fullName;
  final String? phoneNumber;
  final AddressType? addressType;
  final String? address;
  final String? profileImageUrl;
  final String? bio;
  final AppLanguage? preferredLanguage;
  final SubscriptionType? subscriptionType;
  final UiTheme? uiTheme;
  final bool isEmailVerified;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName!.trim() : email;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    final a = parts.first.isNotEmpty ? parts.first[0] : '?';
    final b = parts.length > 1 && parts.last.isNotEmpty ? parts.last[0] : '';
    return (a + b).toUpperCase();
  }
}

/// Lightweight version returned by GET /profile/me/summary.
class UserProfileSummary {
  const UserProfileSummary({
    required this.userId,
    required this.email,
    required this.role,
    this.fullName,
    this.profileImageUrl,
    this.preferredLanguage,
    this.uiTheme,
  });

  final String userId;
  final String email;
  final UserRole role;
  final String? fullName;
  final String? profileImageUrl;
  final AppLanguage? preferredLanguage;
  final UiTheme? uiTheme;
}

/// PATCH /profile/me: only non-null fields are sent.
class ProfileUpdateParams {
  const ProfileUpdateParams({
    this.fullName,
    this.phoneNumber,
    this.addressType,
    this.address,
    this.profileImageUrl,
    this.bio,
    this.preferredLanguage,
    this.uiTheme,
  });

  final String? fullName;
  final String? phoneNumber;
  final AddressType? addressType;
  final String? address;
  final String? profileImageUrl;
  final String? bio;
  final AppLanguage? preferredLanguage;
  final UiTheme? uiTheme;
}
