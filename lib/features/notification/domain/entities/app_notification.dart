enum NotificationCategory { important, promotional }

enum NotificationType {
  bookingRequested,
  bookingAccepted,
  bookingConfirmed,
  bookingRejected,
  bookingCancelled,
  bookingCheckedIn,
  bookingCompleted,
  bookingNoShow,
  bookingPaymentRequired,
  questionAsked,
  questionReplied,
  promotion,
  announcement,
  unknown,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.category,
    required this.type,
    required this.title,
    required this.message,
    this.referenceType,
    this.referenceId,
    this.read = false,
    this.readAt,
    this.createdAt,
  });

  final String id;
  final NotificationCategory category;
  final NotificationType type;
  final String title;
  final String message;
  final String? referenceType;
  final String? referenceId;
  final bool read;
  final DateTime? readAt;
  final DateTime? createdAt;

  AppNotification copyWith({bool? read, DateTime? readAt}) => AppNotification(
        id: id,
        category: category,
        type: type,
        title: title,
        message: message,
        referenceType: referenceType,
        referenceId: referenceId,
        read: read ?? this.read,
        readAt: readAt ?? this.readAt,
        createdAt: createdAt,
      );
}
