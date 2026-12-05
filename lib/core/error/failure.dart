enum FailureType {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  validation,
  conflict,
  server,
  cancelled,
  unknown,
}

class FieldError {
  const FieldError({required this.field, required this.message});
  final String field;
  final String message;
}

/// What every repository returns on the error side. UI never sees DioException.
class Failure {
  const Failure({
    required this.type,
    required this.message,
    this.code,
    this.statusCode,
    this.fieldErrors = const [],
  });

  final FailureType type;
  final String message;
  final String? code;
  final int? statusCode;
  final List<FieldError> fieldErrors;

  /// Server-provided message for a specific request field, if any.
  String? errorFor(String field) {
    for (final e in fieldErrors) {
      if (e.field == field) return e.message;
    }
    return null;
  }

  String get displayMessage {
    switch (type) {
      case FailureType.network:
        return 'No connection. Check your internet and try again.';
      case FailureType.timeout:
        return 'The server took too long to respond. Please try again.';
      case FailureType.server:
        return message.isNotEmpty
            ? message
            : 'Something went wrong on our side. Please try again.';
      default:
        return message.isNotEmpty ? message : 'Something went wrong.';
    }
  }

  @override
  String toString() => 'Failure($type, $statusCode, $message)';
}

/// Thrown by the data layer, converted to [Failure] inside repositories.
class ApiException implements Exception {
  const ApiException(this.failure);
  final Failure failure;
  @override
  String toString() => 'ApiException(${failure.message})';
}
