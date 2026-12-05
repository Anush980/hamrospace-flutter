import 'package:hamrospace/core/error/failure.dart';

/// Minimal success/failure union so no extra package is needed.
sealed class Result<T> {
  const Result();

  R fold<R>(R Function(Failure failure) onFailure, R Function(T data) onSuccess) {
    final self = this;
    switch (self) {
      case Success<T>():
        return onSuccess(self.data);
      case Err<T>():
        return onFailure(self.failure);
    }
  }

  Result<R> map<R>(R Function(T data) transform) {
    final self = this;
    switch (self) {
      case Success<T>():
        return Success(transform(self.data));
      case Err<T>():
        return Err(self.failure);
    }
  }
}

final class Success<T> extends Result<T> {
  const Success(this.data);
  final T data;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}

/// Runs [body], converting [ApiException] into [Err]. Used by every repository.
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Success(await body());
  } on ApiException catch (e) {
    return Err(e.failure);
  } catch (e) {
    return Err(Failure(type: FailureType.unknown, message: e.toString()));
  }
}
