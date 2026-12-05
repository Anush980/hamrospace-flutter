import 'package:dio/dio.dart';
import 'package:hamrospace/core/network/token_refresher.dart';
import 'package:hamrospace/core/storage/token_storage.dart';

/// Attaches the bearer token and transparently refreshes it on a 401.
///
/// [QueuedInterceptor] processes errors one at a time, so when several requests
/// 401 together only the first triggers a refresh; the rest see the new token
/// and just retry.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required TokenStorage tokens,
    required TokenRefresher refresher,
    required Dio retryDio,
    required void Function() onSessionExpired,
  })  : _tokens = tokens,
        _refresher = refresher,
        _retryDio = retryDio,
        _onSessionExpired = onSessionExpired;

  /// Set `extra[skipAuthKey] = true` on public endpoints (login, register...).
  static const skipAuthKey = 'skipAuth';

  final TokenStorage _tokens;
  final TokenRefresher _refresher;
  final Dio _retryDio; // bare Dio, avoids queue deadlocks
  final void Function() _onSessionExpired;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[skipAuthKey] != true) {
      final token = await _tokens.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    final is401 = err.response?.statusCode == 401;
    if (!is401 || request.extra[skipAuthKey] == true) {
      return handler.next(err);
    }

    final sent = request.headers['Authorization'];
    // No bearer token was attached (guest / public request): nothing to refresh.
    if (sent is! String || !sent.startsWith('Bearer ')) {
      return handler.next(err);
    }

    final current = await _tokens.accessToken;
    // Tokens were already cleared (another queued 401 just failed to refresh):
    // don't fire the session-expired event again.
    if (current == null || current.isEmpty) {
      return handler.next(err);
    }
    final alreadyRefreshed = sent != 'Bearer $current';

    if (!alreadyRefreshed) {
      final outcome = await _refresher.refresh();
      switch (outcome) {
        case RefreshOutcome.refreshed:
          break;
        case RefreshOutcome.rejected:
          await _tokens.clear();
          _onSessionExpired();
          return handler.next(err);
        case RefreshOutcome.unavailable:
          return handler.next(err);
      }
    }

    try {
      final token = await _tokens.accessToken;
      request.headers['Authorization'] = 'Bearer $token';
      final response = await _retryDio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
