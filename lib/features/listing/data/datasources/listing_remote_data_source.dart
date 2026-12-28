import 'package:hamrospace/core/error/failure.dart';
import 'dart:io';

import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/presigned_uploader.dart';
import 'package:hamrospace/core/utils/image_types.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/listing/data/models/listing_model.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';

class ListingRemoteDataSource {
  const ListingRemoteDataSource(this._api, this._uploader);
  final ApiClient _api;
  final PresignedUploader _uploader;

  PageResult<ListingSummary> _page(Object? d) =>
      PageResult.fromJson(d, ListingModel.summaryFromJson);

  Future<PageResult<ListingSummary>> search(
          ListingFilter filter, PageRequest page) =>
      _api.get(
        ApiEndpoints.listings,
        query: {...ListingModel.filterToQuery(filter), ...page.toQuery()},
        parse: _page,
      );

  Future<PageResult<ListingSummary>> myListings(
          ListingFilter filter, PageRequest page) =>
      _api.get(
        ApiEndpoints.myListings,
        query: {...ListingModel.filterToQuery(filter), ...page.toQuery()},
        parse: _page,
      );

  Future<ListingDetail> getById(String id) =>
      _api.get(ApiEndpoints.listing(id), parse: ListingModel.detailFromJson);

  Future<ListingDetail> create(ListingCreateParams p) => _api.post(
        ApiEndpoints.listingCreate,
        body: ListingModel.createToJson(p),
        headers: p.idempotencyKey == null
            ? null
            : {'Idempotency-Key': p.idempotencyKey!},
        parse: ListingModel.detailFromJson,
      );

  Future<ListingDetail> update(String id, ListingUpdateParams p) => _api.patch(
        ApiEndpoints.listing(id),
        body: ListingModel.updateToJson(p),
        parse: ListingModel.detailFromJson,
      );

  Future<void> delete(String id) =>
      _api.delete(ApiEndpoints.listing(id), parse: ignoreData);

  Future<ListingSummary> toggleActive(String id) =>
      _api.patch(ApiEndpoints.listingToggleActive(id),
          parse: ListingModel.summaryFromJson);

  Future<ListingDetail> resubmit(String id) =>
      _api.post(ApiEndpoints.listingResubmit(id),
          parse: ListingModel.detailFromJson);

  /// 1) POST presign (max 10 files)  2) PUT each file to its uploadUrl  3) PUT sync with the ordered keys.
  Future<List<ListingImage>> uploadImages(
      String listingId, List<String> filePaths) async {
    final keys = await uploadImageFiles(listingId, filePaths);
    if (keys.isEmpty) return const [];
    return syncImages(listingId, keys);
  }

  /// Presigns and uploads [filePaths], returning their storage keys in the same order.
  /// The gallery is not touched until [syncImages] is called.
  Future<List<String>> uploadImageFiles(
      String listingId, List<String> filePaths) async {
    if (filePaths.isEmpty) return const [];
    final types = <String>[];
    for (final path in filePaths) {
      final type = imageContentType(path);
      if (type == null) {
        throw ApiException(Failure(
          type: FailureType.validation,
          message:
              'Only JPG, PNG or WEBP photos can be uploaded (${fileNameOf(path)}).',
        ));
      }
      types.add(type);
    }
    final presigned = await _api.post<List<PresignedFile>>(
      ApiEndpoints.listingImagesPresign(listingId),
      body: {
        'files': [
          for (var i = 0; i < filePaths.length; i++)
            {
              'fileName': fileNameOf(filePaths[i]),
              'contentType': types[i],
              'size': File(filePaths[i]).lengthSync()
            },
        ],
      },
      parse: (d) => asList(asJson(d)['files'], PresignedFile.fromJson),
    );
    if (presigned.length != filePaths.length) {
      throw const ApiException(Failure(
          type: FailureType.server,
          message: 'The server did not return an upload URL for every photo.'));
    }
    for (var i = 0; i < filePaths.length; i++) {
      await _uploader.put(
          url: presigned[i].uploadUrl,
          path: filePaths[i],
          contentType: types[i]);
    }
    return presigned.map((e) => e.objectKey).toList();
  }

  /// Replaces the listing gallery with [objectKeys] in order (first = cover).
  Future<List<ListingImage>> syncImages(
          String listingId, List<String> objectKeys) =>
      _api.put<List<ListingImage>>(
        ApiEndpoints.listingImagesSync(listingId),
        body: {'objectKeys': objectKeys},
        parse: (d) =>
            asList(asJson(d)['listingImages'], ListingModel.imageFromJson),
      );

  Future<void> reportListing(
    String listingId, {
    required String reason,
    String? message,
  }) =>
      _api.post(
        '${ApiEndpoints.listing(listingId)}/report',
        body: {
          'reason': reason,
          if (message != null && message.trim().isNotEmpty)
            'message': message.trim(),
        },
        parse: ignoreData,
      );
}
