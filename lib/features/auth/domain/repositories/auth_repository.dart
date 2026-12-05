import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';

abstract interface class AuthRepository {
  /// True if a refresh token is stored on this device.
  Future<bool> hasStoredSession();

  /// Forget tokens locally (no network call).
  Future<void> clearLocalSession();

  Future<Result<AuthSession>> login({
    required String email,
    required String password,
    bool rememberMe = false,
  });

  Future<Result<AuthSession>> register({
    required String fullName,
    required String email,
    required String password,
    required bool termsAccepted,
  });

  /// Always clears local tokens, even if the server call fails.
  Future<Result<void>> logout();

  Future<Result<void>> forgotPassword(String email);

  Future<Result<void>> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  });

  /// Server returns fresh tokens after a password change.
  Future<Result<AuthSession>> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<Result<void>> verifyEmail(String token);
  Future<Result<void>> resendVerification();
}
