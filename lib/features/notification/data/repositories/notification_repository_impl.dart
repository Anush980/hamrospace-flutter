import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/notification/data/datasources/notification_remote_data_source.dart';
import 'package:hamrospace/features/notification/domain/entities/app_notification.dart';
import 'package:hamrospace/features/notification/domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  const NotificationRepositoryImpl(this._remote);
  final NotificationRemoteDataSource _remote;

  @override
  Future<Result<PageResult<AppNotification>>> getNotifications({
    NotificationCategory? category,
    PageRequest page = const PageRequest(),
  }) =>
      guard(() => _remote.getNotifications(category: category, page: page));

  @override
  Future<Result<int>> getUnreadCount() => guard(_remote.getUnreadCount);

  @override
  Future<Result<void>> markAsRead(String id) => guard(() => _remote.markAsRead(id));

  @override
  Future<Result<void>> markAllAsRead() => guard(_remote.markAllAsRead);

  @override
  Future<Result<PageResult<AppNotification>>> getPublicNotifications({
    PageRequest page = const PageRequest(),
  }) =>
      guard(() => _remote.getPublicNotifications(page: page));
}
