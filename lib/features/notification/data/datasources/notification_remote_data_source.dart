import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/notification/data/models/notification_model.dart';
import 'package:hamrospace/features/notification/domain/entities/app_notification.dart';

class NotificationRemoteDataSource {
  const NotificationRemoteDataSource(this._api);
  final ApiClient _api;

  Future<PageResult<AppNotification>> getNotifications({
    NotificationCategory? category,
    PageRequest page = const PageRequest(),
  }) =>
      _api.get(
        ApiEndpoints.notifications,
        query: {
          ...page.toQuery(),
          if (category != null) 'category': category.apiValue,
        },
        parse: (d) => PageResult.fromJson(d, NotificationModel.fromJson),
      );

  Future<int> getUnreadCount() => _api.get(
        ApiEndpoints.notificationsUnreadCount,
        parse: (d) => asInt(asJson(d)['unreadCount']) ?? 0,
      );

  Future<void> markAsRead(String id) => _api.patch(
        ApiEndpoints.notificationRead(id),
        parse: ignoreData,
      );

  Future<void> markAllAsRead() => _api.patch(
        ApiEndpoints.notificationsReadAll,
        parse: ignoreData,
      );

  Future<void> registerDeviceToken({
    required String token,
    String? platform,
  }) =>
      _api.post(
        ApiEndpoints.notificationDevices,
        body: {
          'token': token,
          if (platform != null) 'platform': platform,
        },
        parse: ignoreData,
      );

  Future<void> unregisterDeviceToken(String token) => _api.delete(
        ApiEndpoints.notificationDevices,
        query: {'token': token},
        parse: ignoreData,
      );

  Future<PageResult<AppNotification>> getPublicNotifications({
    PageRequest page = const PageRequest(),
  }) =>
      _api.get(
        '${ApiEndpoints.notifications}/public',
        query: page.toQuery(),
        auth: false,
        parse: (d) => PageResult.fromJson(d, NotificationModel.fromJson),
      );
}
