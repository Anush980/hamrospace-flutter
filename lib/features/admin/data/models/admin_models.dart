import 'package:hamrospace/core/utils/enum_codec.dart';
import 'package:hamrospace/core/utils/json_helpers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';

class AdminUser {
  const AdminUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.status,
    required this.emailVerified,
    this.blockedReason,
  });
  final String id;
  final String email;
  final String fullName;
  final String role;
  final String status;
  final bool emailVerified;
  final String? blockedReason;

  factory AdminUser.fromJson(Map<String, dynamic> j) => AdminUser(
        id: j['id'].toString(),
        email: j['email'] as String? ?? '',
        fullName: j['fullName'] as String? ?? '',
        role: j['role']?.toString() ?? 'USER',
        status: j['status']?.toString() ?? 'ACTIVE',
        emailVerified: j['emailVerified'] as bool? ?? false,
        blockedReason: j['blockedReason'] as String?,
      );
}

class AdminListing {
  const AdminListing({
    required this.id,
    required this.title,
    required this.address,
    required this.rent,
    required this.status,
    required this.verified,
    required this.active,
    this.ownerName,
    this.rejectionReason,
    this.coverImageUrl,
    this.area,
    this.propertyType = PropertyType.room,
    this.roomType = RoomType.entirePlace,
    this.pricingType = PricingType.perMonth,
  });
  final String id;
  final String title;
  final String address;
  final double rent;
  final String status;
  final bool verified;
  final bool active;
  final String? ownerName;
  final String? rejectionReason;
  final String? coverImageUrl;
  final String? area;
  final PropertyType propertyType;
  final RoomType roomType;
  final PricingType pricingType;

  factory AdminListing.fromJson(Map<String, dynamic> j) => AdminListing(
        id: j['id'].toString(),
        title: j['title'] as String? ?? '',
        address: j['address'] as String? ?? '',
        rent: (j['rent'] as num?)?.toDouble() ?? 0,
        status: j['status']?.toString() ?? '',
        verified: j['verified'] as bool? ?? false,
        active: j['active'] as bool? ?? true,
        ownerName: (j['ownerName'] ?? j['host']?['fullName']) as String?,
        rejectionReason: j['rejectionReason'] as String?,
        coverImageUrl: j['coverImageUrl'] as String?,
        area: j['area'] as String?,
        propertyType: enumFromApi(PropertyType.values, j['propertyType'],
            fallback: PropertyType.room),
        roomType: enumFromApi(RoomType.values, j['roomType'],
            fallback: RoomType.entirePlace),
        pricingType: enumFromApi(PricingType.values, j['pricingType'],
            fallback: PricingType.perMonth),
      );
}

class AdminReview {
  const AdminReview({
    required this.id,
    required this.listingId,
    required this.rating,
    required this.comment,
    required this.hidden,
    this.reviewerName,
    this.imageUrls = const [],
  });
  final String id;
  final String listingId;
  final int rating;
  final String comment;
  final bool hidden;
  final String? reviewerName;
  final List<String> imageUrls;

  factory AdminReview.fromJson(Map<String, dynamic> j) => AdminReview(
        id: j['id'].toString(),
        listingId: j['listingId']?.toString() ?? '',
        rating: (j['rating'] as num?)?.toInt() ?? 0,
        comment: j['comment'] as String? ?? '',
        hidden: j['hidden'] as bool? ?? false,
        reviewerName: (j['reviewerName'] ?? j['reviewer']?['fullName']) as String?,
        imageUrls: asStringList(j['imageUrls']),
      );
}


class AdminRefundRequest {
  const AdminRefundRequest({
    required this.id,
    required this.listingTitle,
    required this.guestName,
    required this.status,
    required this.bookingFeeStatus,
    this.bookingFeeAmount,
    this.platformFeeAmount,
    this.refundAmount,
    this.totalPrice,
  });
  final String id;
  final String listingTitle;
  final String guestName;
  final String status;
  final String bookingFeeStatus;
  final double? bookingFeeAmount;
  final double? platformFeeAmount;
  final double? refundAmount;
  final double? totalPrice;

  factory AdminRefundRequest.fromJson(Map<String, dynamic> j) => AdminRefundRequest(
        id: j['id'].toString(),
        listingTitle: j['listingTitle'] as String? ?? 'Booking',
        guestName: j['guestName'] as String? ?? 'Guest',
        status: j['status']?.toString() ?? '',
        bookingFeeStatus: j['bookingFeeStatus']?.toString() ?? '',
        bookingFeeAmount: (j['bookingFeeAmount'] as num?)?.toDouble(),
        platformFeeAmount: (j['platformFeeAmount'] as num?)?.toDouble(),
        refundAmount: (j['refundAmount'] as num?)?.toDouble(),
        totalPrice: (j['totalPrice'] as num?)?.toDouble(),
      );
}

class AdminBroadcast {
  const AdminBroadcast({
    required this.broadcastId,
    required this.type,
    required this.title,
    required this.message,
    required this.status,
    required this.recurrence,
    required this.recipientCount,
    this.scheduledAt,
    this.sentAt,
    this.createdAt,
  });

  final String broadcastId;
  final String type;
  final String title;
  final String message;
  final String status;
  final String recurrence;
  final int recipientCount;
  final DateTime? scheduledAt;
  final DateTime? sentAt;
  final DateTime? createdAt;

  bool get isScheduled => status.toUpperCase() == 'SCHEDULED';
  bool get isRecurring =>
      recurrence.toUpperCase() == 'DAILY' ||
      recurrence.toUpperCase() == 'WEEKLY';
  bool get canStop =>
      status.toUpperCase() != 'CANCELLED' && (isScheduled || isRecurring);

  factory AdminBroadcast.fromJson(Map<String, dynamic> j) => AdminBroadcast(
        broadcastId: (j['broadcastId'] ?? j['id'] ?? '').toString(),
        type: j['type']?.toString() ?? 'ANNOUNCEMENT',
        title: j['title'] as String? ?? '',
        message: j['message'] as String? ?? '',
        status: j['status']?.toString() ?? 'SENT',
        recurrence: j['recurrence']?.toString() ?? 'NONE',
        recipientCount: (j['recipientCount'] as num?)?.toInt() ?? 0,
        scheduledAt: DateTime.tryParse(j['scheduledAt']?.toString() ?? ''),
        sentAt: DateTime.tryParse(j['sentAt']?.toString() ?? ''),
        createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? ''),
      );
}

class AdminReportedListingSummary {
  const AdminReportedListingSummary({
    required this.listingId,
    required this.listingTitle,
    required this.listingAddress,
    required this.listingStatus,
    required this.verified,
    required this.active,
    required this.reportCount,
    required this.openReportCount,
    this.coverImageUrl,
    this.latestReportedAt,
  });

  final String listingId;
  final String listingTitle;
  final String listingAddress;
  final String listingStatus;
  final bool verified;
  final bool active;
  final String? coverImageUrl;
  final int reportCount;
  final int openReportCount;
  final DateTime? latestReportedAt;

  factory AdminReportedListingSummary.fromJson(Map<String, dynamic> j) =>
      AdminReportedListingSummary(
        listingId: (j['listingId'] ?? '').toString(),
        listingTitle: j['listingTitle'] as String? ?? 'Listing',
        listingAddress: j['listingAddress'] as String? ?? '',
        listingStatus: j['listingStatus']?.toString() ?? '',
        verified: j['verified'] as bool? ?? false,
        active: j['active'] as bool? ?? true,
        coverImageUrl: j['coverImageUrl'] as String?,
        reportCount: (j['reportCount'] as num?)?.toInt() ?? 0,
        openReportCount: (j['openReportCount'] as num?)?.toInt() ?? 0,
        latestReportedAt:
            DateTime.tryParse(j['latestReportedAt']?.toString() ?? ''),
      );
}

class AdminListingReport {
  const AdminListingReport({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingAddress,
    required this.reporterId,
    required this.reporterEmail,
    required this.reason,
    required this.status,
    this.reporterName,
    this.message,
    this.createdAt,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String listingAddress;
  final String reporterId;
  final String? reporterName;
  final String reporterEmail;
  final String reason;
  final String? message;
  final String status;
  final DateTime? createdAt;

  String get reasonLabel => switch (reason.toUpperCase()) {
        'LISTING_MISMATCH' => 'Listing doesn\u2019t match photos',
        'UNFRIENDLY_BEHAVIOUR' => 'Unfriendly behaviour',
        'MISLEADING_PRICE' => 'Misleading price / fees',
        'FAKE_OR_SCAM' => 'Fake listing / scam',
        'UNAVAILABLE_OR_RENTED' => 'Already rented / unavailable',
        'INAPPROPRIATE_CONTENT' => 'Inappropriate content',
        _ => 'Other',
      };

  factory AdminListingReport.fromJson(Map<String, dynamic> j) =>
      AdminListingReport(
        id: (j['id'] ?? '').toString(),
        listingId: (j['listingId'] ?? '').toString(),
        listingTitle: j['listingTitle'] as String? ?? 'Listing',
        listingAddress: j['listingAddress'] as String? ?? '',
        reporterId: (j['reporterId'] ?? '').toString(),
        reporterName: j['reporterName'] as String?,
        reporterEmail: j['reporterEmail'] as String? ?? '',
        reason: j['reason']?.toString() ?? 'OTHER',
        message: j['message'] as String?,
        status: j['status']?.toString() ?? 'OPEN',
        createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? ''),
      );
}

String appReportTopicLabel(String topic) => switch (topic.toUpperCase()) {
      'APP_CRASH_OR_FREEZE' => 'App crashes or freezes',
      'BOOKING_OR_PAYMENT_ISSUE' => 'Booking or payment issue',
      'MAP_OR_LOCATION_ISSUE' => 'Map or location not working',
      'NOTIFICATION_ISSUE' => 'Notifications not arriving',
      'LOGIN_OR_ACCOUNT_ISSUE' => 'Login or account problem',
      'UI_OR_DISPLAY_BUG' => 'UI or display bug',
      _ => 'Other',
    };

class AdminAppReportTopicSummary {
  const AdminAppReportTopicSummary({
    required this.topic,
    required this.reportCount,
    required this.openReportCount,
    this.latestReportedAt,
  });

  final String topic;
  final int reportCount;
  final int openReportCount;
  final DateTime? latestReportedAt;

  String get topicLabel => appReportTopicLabel(topic);

  factory AdminAppReportTopicSummary.fromJson(Map<String, dynamic> j) =>
      AdminAppReportTopicSummary(
        topic: j['topic']?.toString() ?? 'OTHER',
        reportCount: (j['reportCount'] as num?)?.toInt() ?? 0,
        openReportCount: (j['openReportCount'] as num?)?.toInt() ?? 0,
        latestReportedAt:
            DateTime.tryParse(j['latestReportedAt']?.toString() ?? ''),
      );
}

class AdminAppReport {
  const AdminAppReport({
    required this.id,
    required this.reporterId,
    required this.reporterEmail,
    required this.topic,
    required this.status,
    this.reporterName,
    this.message,
    this.platform,
    this.appVersion,
    this.createdAt,
  });

  final String id;
  final String reporterId;
  final String? reporterName;
  final String reporterEmail;
  final String topic;
  final String? message;
  final String? platform;
  final String? appVersion;
  final String status;
  final DateTime? createdAt;

  String get topicLabel => appReportTopicLabel(topic);

  factory AdminAppReport.fromJson(Map<String, dynamic> j) => AdminAppReport(
        id: (j['id'] ?? '').toString(),
        reporterId: (j['reporterId'] ?? '').toString(),
        reporterName: j['reporterName'] as String?,
        reporterEmail: j['reporterEmail'] as String? ?? '',
        topic: j['topic']?.toString() ?? 'OTHER',
        message: j['message'] as String?,
        platform: j['platform'] as String?,
        appVersion: j['appVersion'] as String?,
        status: j['status']?.toString() ?? 'OPEN',
        createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? ''),
      );
}
