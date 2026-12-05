import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';
import 'package:hamrospace/features/auth/domain/repositories/auth_repository.dart';
import 'package:hamrospace/features/profile/domain/repositories/profile_repository.dart';

class LoginUseCase {
  const LoginUseCase(this._repo);
  final AuthRepository _repo;
  Future<Result<AuthSession>> call({
    required String email,
    required String password,
    bool rememberMe = false,
  }) =>
      _repo.login(email: email.trim(), password: password, rememberMe: rememberMe);
}

class RegisterUseCase {
  const RegisterUseCase(this._repo);
  final AuthRepository _repo;
  Future<Result<AuthSession>> call({
    required String fullName,
    required String email,
    required String password,
    required bool termsAccepted,
  }) =>
      _repo.register(
        fullName: fullName.trim(),
        email: email.trim(),
        password: password,
        termsAccepted: termsAccepted,
      );
}

class LogoutUseCase {
  const LogoutUseCase(this._repo);
  final AuthRepository _repo;
  Future<Result<void>> call() => _repo.logout();
}

class ForgotPasswordUseCase {
  const ForgotPasswordUseCase(this._repo);
  final AuthRepository _repo;
  Future<Result<void>> call(String email) => _repo.forgotPassword(email.trim());
}

class ResetPasswordUseCase {
  const ResetPasswordUseCase(this._repo);
  final AuthRepository _repo;
  Future<Result<void>> call({
    required String email,
    required String token,
    required String newPassword,
  }) =>
      _repo.resetPassword(email: email.trim(), token: token.trim(), newPassword: newPassword);
}

class ChangePasswordUseCase {
  const ChangePasswordUseCase(this._repo);
  final AuthRepository _repo;
  Future<Result<AuthSession>> call({
    required String currentPassword,
    required String newPassword,
  }) =>
      _repo.changePassword(currentPassword: currentPassword, newPassword: newPassword);
}

class VerifyEmailUseCase {
  const VerifyEmailUseCase(this._repo);
  final AuthRepository _repo;
  Future<Result<void>> call(String token) => _repo.verifyEmail(token.trim());
}

class ResendVerificationUseCase {
  const ResendVerificationUseCase(this._repo);
  final AuthRepository _repo;
  Future<Result<void>> call() => _repo.resendVerification();
}

/// App start: if tokens are stored, load the profile to confirm they still work
/// (the network layer refreshes an expired access token automatically).
///
/// Returns `Success(null)` when there is no stored session.
class RestoreSessionUseCase {
  const RestoreSessionUseCase(this._auth, this._profile);
  final AuthRepository _auth;
  final ProfileRepository _profile;

  Future<Result<AuthUser?>> call() async {
    if (!await _auth.hasStoredSession()) return const Success(null);

    final result = await _profile.getMyProfile();
    switch (result) {
      case Success(:final data):
        return Success(AuthUser(
          email: data.email,
          fullName: data.fullName ?? '',
          role: data.role,
          emailVerified: data.isEmailVerified,
        ));
      case Err(:final failure):
        // Dead session (refresh rejected too): forget it. Network errors keep tokens.
        if (failure.type == FailureType.unauthorized) await _auth.clearLocalSession();
        return Err(failure);
    }
  }
}
