import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/home_service/data/datasources/home_service_remote_data_source.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';

class HomeServiceRepository {
  const HomeServiceRepository(this._remote);
  final HomeServiceRemoteDataSource _remote;

  Future<Result<List<ServiceCategory>>> getCategories() =>
      guard(_remote.getCategories);
  Future<Result<List<ServiceOfferingTemplate>>> getTemplates(
          {String? categoryId}) =>
      guard(() => _remote.getTemplates(categoryId: categoryId));

  Future<Result<HomeServiceProvider>> getHomeServiceById(String id,
          {double? latitude, double? longitude}) =>
      guard(() => _remote.getHomeServiceById(id,
          latitude: latitude, longitude: longitude));

  Future<Result<PageResult<HomeServiceProvider>>> getHomeServices({
    String? categoryId,
    String? city,
    String? q,
    double? latitude,
    double? longitude,
    double? radiusKm,
    PageRequest page = const PageRequest(),
  }) =>
      guard(() => _remote.getHomeServices(
            categoryId: categoryId,
            city: city,
            q: q,
            latitude: latitude,
            longitude: longitude,
            radiusKm: radiusKm,
            page: page,
          ));

  Future<Result<List<ServiceCategory>>> getAdminCategories() =>
      guard(_remote.getAdminCategories);
  Future<Result<ServiceCategory>> createCategory(Map<String, dynamic> body) =>
      guard(() => _remote.createCategory(body));
  Future<Result<ServiceCategory>> updateCategory(
          String id, Map<String, dynamic> body) =>
      guard(() => _remote.updateCategory(id, body));
  Future<Result<void>> deleteCategory(String id) =>
      guard(() => _remote.deleteCategory(id));

  Future<Result<List<ServiceOfferingTemplate>>> getAdminTemplates(
          {String? categoryId}) =>
      guard(() => _remote.getAdminTemplates(categoryId: categoryId));
  Future<Result<ServiceOfferingTemplate>> createTemplate(
          Map<String, dynamic> body) =>
      guard(() => _remote.createTemplate(body));
  Future<Result<ServiceOfferingTemplate>> updateTemplate(
          String id, Map<String, dynamic> body) =>
      guard(() => _remote.updateTemplate(id, body));
  Future<Result<void>> deleteTemplate(String id) =>
      guard(() => _remote.deleteTemplate(id));

  Future<Result<PageResult<HomeServiceProvider>>> getAdminHomeServices({
    String? categoryId,
    bool? active,
    String? status,
    String? q,
    PageRequest page = const PageRequest(),
  }) =>
      guard(() => _remote.getAdminHomeServices(
          categoryId: categoryId,
          active: active,
          status: status,
          q: q,
          page: page));

  Future<Result<HomeServiceProvider>> createHomeService(
          Map<String, dynamic> body) =>
      guard(() => _remote.createHomeService(body));
  Future<Result<HomeServiceProvider>> updateHomeService(
          String id, Map<String, dynamic> body) =>
      guard(() => _remote.updateHomeService(id, body));
  Future<Result<void>> deleteHomeService(String id) =>
      guard(() => _remote.deleteHomeService(id));
  Future<Result<HomeServiceProvider>> updateApproval(
    String id,
    String status, {
    String? reason,
  }) =>
      guard(() => _remote.updateApproval(id, status, reason: reason));

  Future<Result<HomeServiceProvider>> submitHomeService(
          Map<String, dynamic> body) =>
      guard(() => _remote.submitHomeService(body));
  Future<Result<HomeServiceProvider>> updateMyHomeService(
          String id, Map<String, dynamic> body) =>
      guard(() => _remote.updateMyHomeService(id, body));
  Future<Result<HomeServiceProvider>> toggleMyHomeServiceActive(String id) =>
      guard(() => _remote.toggleMyHomeServiceActive(id));
  Future<Result<void>> deleteMyHomeService(String id) =>
      guard(() => _remote.deleteMyHomeService(id));
  Future<Result<PageResult<HomeServiceProvider>>> getMyHomeServices(
          {PageRequest page = const PageRequest()}) =>
      guard(() => _remote.getMyHomeServices(page: page));

  Future<Result<HomeServiceProvider>> uploadImage(String id, String filePath) =>
      guard(() => _remote.uploadImage(id, filePath));
  Future<Result<HomeServiceProvider>> removeImage(String id) =>
      guard(() => _remote.removeImage(id));
}
