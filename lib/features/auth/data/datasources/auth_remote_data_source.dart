import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/features/auth/data/models/auth_session_model.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';

class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._api);
  final ApiClient _api;

  Future<AuthSession> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) =>
      _api.post(
        ApiEndpoints.login,
        auth: false,
        body: {'email': email, 'password': password, 'rememberMe': rememberMe},
        parse: AuthSessionModel.fromJson,
      );

  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
    required bool termsAccepted,
  }) =>
      _api.post(
        ApiEndpoints.register,
        auth: false,
        body: {
          'fullName': fullName,
          'email': email,
          'password': password,
          'termsAccepted': termsAccepted,
        },
        parse: AuthSessionModel.fromJson,
      );

  Future<void> logout(String refreshToken) => _api.post(
        ApiEndpoints.logout,
        body: {'refreshToken': refreshToken},
        parse: ignoreData,
      );

  Future<void> forgotPassword(String email) => _api.post(
        ApiEndpoints.forgotPassword,
        auth: false,
        body: {'email': email},
        parse: ignoreData,
      );

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) =>
      _api.post(
        ApiEndpoints.resetPassword,
        auth: false,
        body: {'email': email, 'token': token, 'newPassword': newPassword},
        parse: ignoreData,
      );

  Future<AuthSession> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _api.post(
        ApiEndpoints.changePassword,
        body: {'currentPassword': currentPassword, 'newPassword': newPassword},
        parse: AuthSessionModel.fromJson,
      );

  Future<void> verifyEmail(String token) => _api.post(
        ApiEndpoints.verifyEmail,
        query: {'token': token},
        parse: ignoreData,
      );

  Future<void> resendVerification() =>
      _api.post(ApiEndpoints.resendVerification, parse: ignoreData);
}
