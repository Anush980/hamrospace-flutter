import 'package:hamrospace/core/utils/enum_codec.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';

class AuthSessionModel {
  const AuthSessionModel._();

  /// AuthResponse: { accessToken, refreshToken, emailVerified, fullName, email, role }
  static AuthSession fromJson(Object? raw) {
    final j = asJson(raw);
    return AuthSession(
      accessToken: '${j['accessToken']}',
      refreshToken: '${j['refreshToken']}',
      user: AuthUser(
        email: '${j['email'] ?? ''}',
        fullName: '${j['fullName'] ?? ''}',
        role: enumFromApi(UserRole.values, j['role'], fallback: UserRole.user),
        emailVerified: j['emailVerified'] == true,
      ),
    );
  }
}
