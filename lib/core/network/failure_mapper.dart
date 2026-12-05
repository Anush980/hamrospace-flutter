import 'package:dio/dio.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/network/api_envelope.dart';

class FailureMapper {
  const FailureMapper._();

  static Failure fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const Failure(type: FailureType.timeout, message: '');
      case DioExceptionType.connectionError:
        return const Failure(type: FailureType.network, message: '');
      case DioExceptionType.cancel:
        return const Failure(type: FailureType.cancelled, message: 'Cancelled');
      case DioExceptionType.badResponse:
        return _fromResponse(e.response);
      default:
        // badCertificate, unknown, and any type Dio adds later (e.g. transformTimeout).
        if (e.response == null) {
          return const Failure(type: FailureType.network, message: '');
        }
        return _fromResponse(e.response);
    }
  }

  static Failure _fromResponse(Response<dynamic>? res) {
    final status = res?.statusCode;
    final env = ApiEnvelope.fromJson(res?.data);
    final message = env.message ??
        (env.errors.isNotEmpty ? env.errors.first.message : '');
    return Failure(
      type: _typeFor(status),
      message: message,
      code: env.code,
      statusCode: status,
      fieldErrors: env.errors,
    );
  }

  static Failure fromEnvelope(ApiEnvelope env, int? status) => Failure(
        type: FailureType.validation,
        message: env.message ?? 'Request failed',
        code: env.code,
        statusCode: status,
        fieldErrors: env.errors,
      );

  static FailureType _typeFor(int? status) {
    if (status == null) return FailureType.unknown;
    if (status == 401) return FailureType.unauthorized;
    if (status == 403) return FailureType.forbidden;
    if (status == 404) return FailureType.notFound;
    if (status == 409) return FailureType.conflict;
    if (status == 400 || status == 422) return FailureType.validation;
    if (status >= 500) return FailureType.server;
    return FailureType.unknown;
  }
}
