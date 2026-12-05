import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';

class AuthUser {
  const AuthUser({
    required this.email,
    required this.fullName,
    required this.role,
    required this.emailVerified,
  });

  final String email;
  final String fullName;
  final UserRole role;
  final bool emailVerified;

  String get displayName => fullName.trim().isNotEmpty ? fullName.trim() : email;

  AuthUser copyWith({bool? emailVerified}) => AuthUser(
        email: email,
        fullName: fullName,
        role: role,
        emailVerified: emailVerified ?? this.emailVerified,
      );
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final AuthUser user;
}
