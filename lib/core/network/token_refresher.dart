import 'package:dio/dio.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/network/api_envelope.dart';
import 'package:hamrospace/core/storage/token_storage.dart';

enum RefreshOutcome {
  /// New tokens stored, request can be retried.
  refreshed,

  /// Server rejected the refresh token: the user must log in again.
  rejected,

  /// Couldn't reach the server: keep the session, surface the original error.
  unavailable,
}

class TokenRefresher {
  TokenRefresher({required Dio bareDio, required TokenStorage tokens})
      : _dio = bareDio,
        _tokens = tokens;

  /// A Dio with NO auth interceptor, so refreshing can't recurse.
  final Dio _dio;
  final TokenStorage _tokens;

  Future<RefreshOutcome> refresh() async {
    final refreshToken = await _tokens.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      return RefreshOutcome.rejected;
    }
    try {
      final res = await _dio.post<Object?>(
        ApiEndpoints.refreshToken,
        data: {'refreshToken': refreshToken},
      );
      final env = ApiEnvelope.fromJson(res.data);
      final data = env.data;
      if (env.success && data is Map && data['accessToken'] is String) {
        await _tokens.save(
          accessToken: data['accessToken'] as String,
          refreshToken: (data['refreshToken'] as String?) ?? refreshToken,
        );
        return RefreshOutcome.refreshed;
      }
      return RefreshOutcome.rejected;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status != null && status >= 400 && status < 500) {
        return RefreshOutcome.rejected;
      }
      return RefreshOutcome.unavailable;
    }
  }
}
