import 'dart:io';

import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/network/presigned_uploader.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/utils/image_types.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/listing/data/models/listing_model.dart';
import 'package:hamrospace/features/review/data/models/review_model.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';

class ReviewRemoteDataSource {
  const ReviewRemoteDataSource(this._api, this._uploader);
  final ApiClient _api;
  final PresignedUploader _uploader;

  Future<Review> create(ReviewCreateParams p) => _api.post(
        ApiEndpoints.reviews,
        body: ReviewModel.createToJson(p),
        parse: ReviewModel.fromJson,
      );

  Future<PageResult<Review>> forListing(String listingId, PageRequest page) => _api.get(
        ApiEndpoints.listingReviews(listingId),
        query: page.toQuery(),
        parse: (d) => PageResult.fromJson(d, ReviewModel.fromJson),
      );

  /// Review photos (max 3): presign -> PUT each file. Returns the object keys to send with the review.
  Future<List<String>> uploadImages(String bookingId, List<String> filePaths) async {
    if (filePaths.isEmpty) return const [];
    if (filePaths.length > 3) {
      throw const ApiException(Failure(type: FailureType.validation, message: 'You can add up to 3 photos to a review.'));
    }
    final types = <String>[];
    for (final path in filePaths) {
      final type = imageContentType(path);
      if (type == null) {
        throw ApiException(Failure(type: FailureType.validation, message: 'Only JPG, PNG or WEBP photos can be uploaded (${fileNameOf(path)}).'));
      }
      types.add(type);
    }
    final presigned = await _api.post<List<PresignedFile>>(
      ApiEndpoints.reviewImagesPresign(bookingId),
      body: {
        'files': [
          for (var i = 0; i < filePaths.length; i++)
            {'fileName': fileNameOf(filePaths[i]), 'contentType': types[i], 'size': File(filePaths[i]).lengthSync()},
        ],
      },
      parse: (d) => asList(asJson(d)['files'], PresignedFile.fromJson),
    );
    if (presigned.length != filePaths.length) {
      throw const ApiException(Failure(type: FailureType.server, message: 'The server did not return an upload URL for every photo.'));
    }
    for (var i = 0; i < filePaths.length; i++) {
      await _uploader.put(url: presigned[i].uploadUrl, path: filePaths[i], contentType: types[i]);
    }
    return presigned.map((e) => e.objectKey).toList();
  }
}
