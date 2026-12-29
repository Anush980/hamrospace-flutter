import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/notification/domain/entities/app_notification.dart';

class NotificationModel {
  const NotificationModel._();

  static AppNotification fromJson(Object? raw) {
    final j = asJson(raw);
    return AppNotification(
      id: '${j['id'] ?? ''}',
      category: _category(j['category'] as String?),
      type: _type(j['type'] as String?),
      title: '${j['title'] ?? ''}',
      message: '${j['message'] ?? ''}',
      referenceType: j['referenceType'] as String?,
      referenceId: j['referenceId'] as String?,
      read: j['read'] == true,
      readAt: asDate(j['readAt']),
      createdAt: asDate(j['createdAt']),
    );
  }

  static NotificationCategory _category(String? raw) => switch (raw) {
        'IMPORTANT' => NotificationCategory.important,
        'PROMOTIONAL' => NotificationCategory.promotional,
        _ => NotificationCategory.important,
      };

  static NotificationType _type(String? raw) => switch (raw) {
        'BOOKING_REQUESTED' => NotificationType.bookingRequested,
        'BOOKING_ACCEPTED' => NotificationType.bookingAccepted,
        'BOOKING_CONFIRMED' => NotificationType.bookingConfirmed,
        'BOOKING_REJECTED' => NotificationType.bookingRejected,
        'BOOKING_CANCELLED' => NotificationType.bookingCancelled,
        'BOOKING_CHECKED_IN' => NotificationType.bookingCheckedIn,
        'BOOKING_COMPLETED' => NotificationType.bookingCompleted,
        'BOOKING_NO_SHOW' => NotificationType.bookingNoShow,
        'BOOKING_PAYMENT_REQUIRED' => NotificationType.bookingPaymentRequired,
        'LISTING_QUESTION_ASKED' => NotificationType.questionAsked,
        'LISTING_QUESTION_REPLIED' => NotificationType.questionReplied,
        'PROMOTION' => NotificationType.promotion,
        'ANNOUNCEMENT' => NotificationType.announcement,
        _ => NotificationType.unknown,
      };
}

extension NotificationCategoryApi on NotificationCategory {
  String get apiValue => switch (this) {
        NotificationCategory.important => 'IMPORTANT',
        NotificationCategory.promotional => 'PROMOTIONAL',
      };
}
