import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/notification/domain/entities/app_notification.dart';

abstract interface class NotificationRepository {
  Future<Result<PageResult<AppNotification>>> getNotifications({
    NotificationCategory? category,
    PageRequest page = const PageRequest(),
  });

  Future<Result<int>> getUnreadCount();

  Future<Result<void>> markAsRead(String id);

  Future<Result<void>> markAllAsRead();

  Future<Result<PageResult<AppNotification>>> getPublicNotifications({
    PageRequest page = const PageRequest(),
  });
}
