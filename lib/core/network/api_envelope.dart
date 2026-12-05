import 'package:hamrospace/core/error/failure.dart';

/// Every backend response is wrapped:
/// { success, message, data, errors:[{field,message}], timeStamp, code }
class ApiEnvelope {
  const ApiEnvelope({
    required this.success,
    this.message,
    this.data,
    this.errors = const [],
    this.code,
  });

  final bool success;
  final String? message;
  final Object? data;
  final List<FieldError> errors;
  final String? code;

  factory ApiEnvelope.fromJson(Object? json) {
    if (json is! Map) {
      return const ApiEnvelope(success: false, message: 'Unexpected server response');
    }
    final rawErrors = json['errors'];
    return ApiEnvelope(
      success: json['success'] == true,
      message: json['message'] is String ? json['message'] as String : null,
      data: json['data'],
      code: json['code'] is String ? json['code'] as String : null,
      errors: rawErrors is List
          ? rawErrors
              .whereType<Map>()
              .map((e) => FieldError(field: '${e['field']}', message: '${e['message']}'))
              .toList()
          : const [],
    );
  }
}
