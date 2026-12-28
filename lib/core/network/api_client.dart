import 'package:dio/dio.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/network/api_envelope.dart';
import 'package:hamrospace/core/network/auth_interceptor.dart';
import 'package:hamrospace/core/network/failure_mapper.dart';

typedef Parser<T> = T Function(Object? data);

/// Thin wrapper over Dio: unwraps the { success, data } envelope and throws
/// [ApiException] so datasources only deal with `data`.
class ApiClient {
  ApiClient(this._dio);
  final Dio _dio;

  Future<T> get<T>(String path,
          {Map<String, dynamic>? query, Map<String, dynamic>? headers, bool auth = true, required Parser<T> parse}) =>
      _send('GET', path, query: query, headers: headers, auth: auth, parse: parse);

  Future<T> post<T>(String path,
          {Object? body, Map<String, dynamic>? query, Map<String, dynamic>? headers, bool auth = true, required Parser<T> parse}) =>
      _send('POST', path, body: body, query: query, headers: headers, auth: auth, parse: parse);

  Future<T> patch<T>(String path,
          {Object? body, Map<String, dynamic>? query, Map<String, dynamic>? headers, bool auth = true, required Parser<T> parse}) =>
      _send('PATCH', path, body: body, query: query, headers: headers, auth: auth, parse: parse);

  Future<T> put<T>(String path,
          {Object? body, Map<String, dynamic>? query, Map<String, dynamic>? headers, bool auth = true, required Parser<T> parse}) =>
      _send('PUT', path, body: body, query: query, headers: headers, auth: auth, parse: parse);

  Future<T> delete<T>(String path,
          {Map<String, dynamic>? query, Map<String, dynamic>? headers, bool auth = true, required Parser<T> parse}) =>
      _send('DELETE', path, query: query, headers: headers, auth: auth, parse: parse);

  Future<T> _send<T>(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers,
    required bool auth,
    required Parser<T> parse,
  }) async {
    try {
      final res = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
          headers: headers,
          extra: {AuthInterceptor.skipAuthKey: !auth},
        ),
      );
      final env = ApiEnvelope.fromJson(res.data);
      if (!env.success) {
        throw ApiException(FailureMapper.fromEnvelope(env, res.statusCode));
      }
      try {
        return parse(env.data);
      } on ApiException {
        rethrow;
      } catch (e) {
        throw ApiException(Failure(
          type: FailureType.unknown,
          message: 'Could not read the server response ($e)',
        ));
      }
    } on DioException catch (e) {
      throw ApiException(FailureMapper.fromDio(e));
    }
  }
}

/// For endpoints that return no `data`.
void ignoreData(Object? _) {}
