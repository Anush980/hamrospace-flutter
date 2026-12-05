import 'dart:io';

import 'package:dio/dio.dart';
import 'package:hamrospace/core/error/failure.dart';

/// Uploads a local file straight to object storage with a presigned URL.
/// Uses a bare Dio: no base URL and NO Authorization header (the URL is already signed).
/// The Content-Type must be exactly the one sent when the URL was requested.
class PresignedUploader {
  PresignedUploader()
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(minutes: 2),
          receiveTimeout: const Duration(seconds: 30),
        ));

  final Dio _dio;

  Future<void> put({required String url, required String path, required String contentType}) async {
    final file = File(path);
    final length = await file.length();
    try {
      await _dio.put<void>(
        url,
        data: file.openRead(),
        options: Options(
          headers: {
            Headers.contentLengthHeader: length,
            Headers.contentTypeHeader: contentType,
          },
          validateStatus: (s) => s != null && s >= 200 && s < 300,
        ),
      );
    } on DioException catch (e) {
      final offline = e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout;
      throw ApiException(Failure(
        type: offline ? FailureType.network : FailureType.unknown,
        message: offline ? '' : 'Could not upload the photo. Please try again.',
      ));
    }
  }
}
