import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/storage/token_storage.dart';
import 'package:hamrospace/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';
import 'package:hamrospace/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required TokenStorage tokens,
  })  : _remote = remote,
        _tokens = tokens;

  final AuthRemoteDataSource _remote;
  final TokenStorage _tokens;

  Future<AuthSession> _persist(AuthSession s) async {
    await _tokens.save(accessToken: s.accessToken, refreshToken: s.refreshToken);
    return s;
  }

  @override
  Future<bool> hasStoredSession() => _tokens.hasTokens;

  @override
  Future<void> clearLocalSession() => _tokens.clear();

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) =>
      guard(() async => _persist(await _remote.login(
            email: email,
            password: password,
            rememberMe: rememberMe,
          )));

  @override
  Future<Result<AuthSession>> register({
    required String fullName,
    required String email,
    required String password,
    required bool termsAccepted,
  }) =>
      guard(() async => _persist(await _remote.register(
            fullName: fullName,
            email: email,
            password: password,
            termsAccepted: termsAccepted,
          )));

  @override
  Future<Result<void>> logout() async {
    final refresh = await _tokens.refreshToken;
    Result<void> result = const Success(null);
    if (refresh != null && refresh.isNotEmpty) {
      result = await guard(() => _remote.logout(refresh));
    }
    await _tokens.clear(); // local logout always succeeds
    return result;
  }

  @override
  Future<Result<void>> forgotPassword(String email) =>
      guard(() => _remote.forgotPassword(email));

  @override
  Future<Result<void>> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) =>
      guard(() => _remote.resetPassword(email: email, token: token, newPassword: newPassword));

  @override
  Future<Result<AuthSession>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      guard(() async => _persist(await _remote.changePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          )));

  @override
  Future<Result<void>> verifyEmail(String token) => guard(() => _remote.verifyEmail(token));

  @override
  Future<Result<void>> resendVerification() => guard(_remote.resendVerification);
}
