import 'dart:io';

import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/network/presigned_uploader.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/utils/image_types.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/home_service/data/models/home_service_models.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';

class HomeServiceRemoteDataSource {
  const HomeServiceRemoteDataSource(this._api, this._uploader);
  final ApiClient _api;
  final PresignedUploader _uploader;

  Future<List<ServiceCategory>> getCategories() => _api.get(
        ApiEndpoints.homeServiceCategories,
        auth: false,
        parse: (d) =>
            asList(d, (e) => ServiceCategoryModel.fromJson(asJson(e))),
      );

  Future<List<ServiceOfferingTemplate>> getTemplates({String? categoryId}) =>
      _api.get(
        ApiEndpoints.homeServiceTemplates,
        auth: false,
        query: {
          if (categoryId != null && categoryId.isNotEmpty)
            'categoryId': categoryId,
        },
        parse: (d) =>
            asList(d, (e) => ServiceOfferingTemplateModel.fromJson(asJson(e))),
      );

  Future<PageResult<HomeServiceProvider>> getHomeServices({
    String? categoryId,
    String? city,
    String? q,
    double? latitude,
    double? longitude,
    double? radiusKm,
    PageRequest page = const PageRequest(),
  }) =>
      _api.get(
        ApiEndpoints.homeServices,
        auth: false,
        query: {
          ...page.toQuery(),
          if (categoryId != null) 'categoryId': categoryId,
          if (city != null && city.isNotEmpty) 'city': city,
          if (q != null && q.isNotEmpty) 'q': q,
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
          if (radiusKm != null) 'radiusKm': radiusKm,
        },
        parse: (d) => PageResult.fromJson(d, HomeServiceProviderModel.fromJson),
      );

  Future<HomeServiceProvider> getHomeServiceById(String id,
          {double? latitude, double? longitude}) =>
      _api.get(
        ApiEndpoints.homeServiceDetail(id),
        auth: false,
        query: {
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
        },
        parse: (d) => HomeServiceProviderModel.fromJson(asJson(d)),
      );

  // Admin
  Future<List<ServiceCategory>> getAdminCategories() => _api.get(
        ApiEndpoints.adminHomeServiceCategories,
        parse: (d) =>
            asList(d, (e) => ServiceCategoryModel.fromJson(asJson(e))),
      );

  Future<ServiceCategory> createCategory(Map<String, dynamic> body) =>
      _api.post(
        ApiEndpoints.adminHomeServiceCategories,
        body: body,
        parse: (d) => ServiceCategoryModel.fromJson(asJson(d)),
      );

  Future<ServiceCategory> updateCategory(
          String id, Map<String, dynamic> body) =>
      _api.put(
        ApiEndpoints.adminHomeServiceCategory(id),
        body: body,
        parse: (d) => ServiceCategoryModel.fromJson(asJson(d)),
      );

  Future<void> deleteCategory(String id) => _api.delete(
        ApiEndpoints.adminHomeServiceCategory(id),
        parse: ignoreData,
      );

  Future<List<ServiceOfferingTemplate>> getAdminTemplates(
          {String? categoryId}) =>
      _api.get(
        ApiEndpoints.adminHomeServiceTemplates,
        query: {
          if (categoryId != null && categoryId.isNotEmpty)
            'categoryId': categoryId,
        },
        parse: (d) =>
            asList(d, (e) => ServiceOfferingTemplateModel.fromJson(asJson(e))),
      );

  Future<ServiceOfferingTemplate> createTemplate(Map<String, dynamic> body) =>
      _api.post(
        ApiEndpoints.adminHomeServiceTemplates,
        body: body,
        parse: (d) => ServiceOfferingTemplateModel.fromJson(asJson(d)),
      );

  Future<ServiceOfferingTemplate> updateTemplate(
          String id, Map<String, dynamic> body) =>
      _api.put(
        ApiEndpoints.adminHomeServiceTemplate(id),
        body: body,
        parse: (d) => ServiceOfferingTemplateModel.fromJson(asJson(d)),
      );

  Future<void> deleteTemplate(String id) => _api.delete(
        ApiEndpoints.adminHomeServiceTemplate(id),
        parse: ignoreData,
      );

  Future<PageResult<HomeServiceProvider>> getAdminHomeServices({
    String? categoryId,
    bool? active,
    String? status,
    String? q,
    PageRequest page = const PageRequest(),
  }) =>
      _api.get(
        ApiEndpoints.adminHomeServices,
        query: {
          ...page.toQuery(),
          if (categoryId != null) 'categoryId': categoryId,
          if (active != null) 'active': active,
          if (status != null && status.isNotEmpty) 'status': status,
          if (q != null && q.isNotEmpty) 'q': q,
        },
        parse: (d) => PageResult.fromJson(d, HomeServiceProviderModel.fromJson),
      );

  Future<HomeServiceProvider> updateApproval(
    String id,
    String status, {
    String? reason,
  }) =>
      _api.patch(
        ApiEndpoints.adminHomeServiceApproval(id),
        query: {
          'status': status,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
        parse: (d) => HomeServiceProviderModel.fromJson(asJson(d)),
      );

  // User submit
  Future<HomeServiceProvider> submitHomeService(Map<String, dynamic> body) =>
      _api.post(
        ApiEndpoints.homeServices,
        body: body,
        parse: (d) => HomeServiceProviderModel.fromJson(asJson(d)),
      );

  Future<HomeServiceProvider> updateMyHomeService(
          String id, Map<String, dynamic> body) =>
      _api.put(
        ApiEndpoints.updateMyHomeService(id),
        body: body,
        parse: (d) => HomeServiceProviderModel.fromJson(asJson(d)),
      );

  Future<HomeServiceProvider> toggleMyHomeServiceActive(String id) =>
      _api.patch(
        ApiEndpoints.toggleMyHomeServiceActive(id),
        parse: (d) => HomeServiceProviderModel.fromJson(asJson(d)),
      );

  Future<void> deleteMyHomeService(String id) => _api.delete(
        ApiEndpoints.homeServiceDetail(id),
        parse: ignoreData,
      );

  /// presign -> PUT to storage -> confirm. The confirm response carries the
  /// updated provider with a resolved public photo URL.
  Future<HomeServiceProvider> uploadImage(String id, String filePath) async {
    final contentType = imageContentType(filePath);
    if (contentType == null) {
      throw const ApiException(Failure(
        type: FailureType.validation,
        message: 'Only JPG, PNG or WEBP photos can be uploaded.',
      ));
    }
    final presigned = await _api.post<HomeServiceUpload>(
      ApiEndpoints.homeServiceImagePresign(id),
      body: {
        'fileName': fileNameOf(filePath),
        'contentType': contentType,
        'size': File(filePath).lengthSync(),
      },
      parse: (d) => HomeServiceUpload.fromJson(asJson(d)),
    );
    await _uploader.put(
      url: presigned.uploadUrl,
      path: filePath,
      contentType: contentType,
    );
    return confirmImage(id, presigned.objectKey);
  }

  Future<HomeServiceProvider> confirmImage(String id, String objectKey) =>
      _api.post(
        ApiEndpoints.homeServiceImageConfirm(id),
        body: {'objectKey': objectKey},
        parse: (d) => HomeServiceProviderModel.fromJson(asJson(d)),
      );

  Future<HomeServiceProvider> removeImage(String id) => _api.delete(
        ApiEndpoints.homeServiceImage(id),
        parse: (d) => HomeServiceProviderModel.fromJson(asJson(d)),
      );

  Future<PageResult<HomeServiceProvider>> getMyHomeServices(
          {PageRequest page = const PageRequest()}) =>
      _api.get(
        ApiEndpoints.myHomeServices,
        query: page.toQuery(),
        parse: (d) => PageResult.fromJson(d, HomeServiceProviderModel.fromJson),
      );

  Future<HomeServiceProvider> createHomeService(Map<String, dynamic> body) =>
      _api.post(
        ApiEndpoints.adminHomeServices,
        body: body,
        parse: (d) => HomeServiceProviderModel.fromJson(asJson(d)),
      );

  Future<HomeServiceProvider> updateHomeService(
          String id, Map<String, dynamic> body) =>
      _api.put(
        ApiEndpoints.adminHomeService(id),
        body: body,
        parse: (d) => HomeServiceProviderModel.fromJson(asJson(d)),
      );

  Future<void> deleteHomeService(String id) => _api.delete(
        ApiEndpoints.adminHomeService(id),
        parse: ignoreData,
      );
}

class HomeServiceUpload {
  const HomeServiceUpload({
    required this.uploadUrl,
    required this.objectKey,
    required this.publicUrl,
    required this.expiresInSeconds,
  });

  final String uploadUrl;
  final String objectKey;
  final String publicUrl;
  final int expiresInSeconds;

  factory HomeServiceUpload.fromJson(Json j) => HomeServiceUpload(
        uploadUrl: '${j['uploadUrl'] ?? ''}',
        objectKey: '${j['objectKey'] ?? ''}',
        publicUrl: '${j['publicUrl'] ?? ''}',
        expiresInSeconds: asInt(j['expiresInSeconds']) ?? 0,
      );
}
