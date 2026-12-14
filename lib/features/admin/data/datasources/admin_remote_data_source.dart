import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/admin/data/models/admin_models.dart';
import 'package:hamrospace/features/amenity/data/models/amenity_model.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/booking/data/models/booking_model.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';

class AdminRemoteDataSource {
  const AdminRemoteDataSource(this._api);
  final ApiClient _api;

  // ── Users ─────────────────────────────────────────────────────────────────

  Future<PageResult<AdminUser>> getUsers({
    int page = 0,
    int size = 50,
    String? keyword,
    String? role,
    String? status,
  }) =>
      _api.get(
        ApiEndpoints.adminUsers,
        query: {
          'pageNumber': page,
          'pageSize': size,
          if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
          if (role != null && role.isNotEmpty) 'role': role,
          if (status != null && status.isNotEmpty) 'status': status,
        },
        parse: (d) => PageResult.fromJson(d, AdminUser.fromJson),
      );

  Future<void> updateUserStatus(String id, String status, {String? reason}) =>
      _api.patch(
        '${ApiEndpoints.adminUsers}/$id/status',
        body: {
          'status': status,
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        },
        parse: ignoreData,
      );

  Future<void> updateUserRole(String id, String role) => _api.patch(
        '${ApiEndpoints.adminUsers}/$id/role',
        body: {'role': role},
        parse: ignoreData,
      );

  Future<void> updateUserVerification(String id, bool verified) => _api.patch(
        '${ApiEndpoints.adminUsers}/$id/verification',
        body: {'verified': verified},
        parse: ignoreData,
      );

  Future<void> sendUserPasswordReset(String id) => _api.post(
        '${ApiEndpoints.adminUsers}/$id/reset-password',
        parse: ignoreData,
      );

  // ── Listings ──────────────────────────────────────────────────────────────

  Future<PageResult<AdminListing>> getListings({
    int page = 0,
    int size = 50,
    String? keyword,
    String? status,
  }) =>
      _api.get(
        ApiEndpoints.adminListings,
        query: {
          'pageNumber': page,
          'pageSize': size,
          if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
          if (status != null && status.isNotEmpty) 'status': status,
        },
        parse: (d) => PageResult.fromJson(d, AdminListing.fromJson),
      );

  Future<void> updateListingStatus(String id, String status, {String? reason}) =>
      _api.patch(
        '${ApiEndpoints.adminListings}/$id/status',
        body: {
          'status': status,
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        },
        parse: ignoreData,
      );

  Future<void> updateListingVerified(String id, bool verified) => _api.patch(
        '${ApiEndpoints.adminListings}/$id/verified',
        body: {'verified': verified},
        parse: ignoreData,
      );

  Future<void> updateListingActive(String id, bool active) => _api.patch(
        '${ApiEndpoints.adminListings}/$id/active',
        body: {'active': active},
        parse: ignoreData,
      );

  // ── Listing Reports ───────────────────────────────────────────────────────

  Future<PageResult<AdminReportedListingSummary>> getReportedListingSummaries({
    int page = 0,
    int size = 50,
  }) =>
      _api.get(
        '${ApiEndpoints.adminListings}/reports/summary',
        query: {'pageNumber': page, 'pageSize': size},
        parse: (d) =>
            PageResult.fromJson(d, AdminReportedListingSummary.fromJson),
      );

  Future<PageResult<AdminListingReport>> getListingReports({
    String? listingId,
    String? status,
    String? reason,
    int page = 0,
    int size = 50,
  }) =>
      _api.get(
        '${ApiEndpoints.adminListings}/reports',
        query: {
          'pageNumber': page,
          'pageSize': size,
          if (listingId != null && listingId.isNotEmpty) 'listingId': listingId,
          if (status != null && status.isNotEmpty) 'status': status,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
        },
        parse: (d) => PageResult.fromJson(d, AdminListingReport.fromJson),
      );

  Future<void> updateListingReportStatus(String reportId, String status) =>
      _api.patch(
        '${ApiEndpoints.adminListings}/reports/$reportId/status',
        body: {'status': status},
        parse: ignoreData,
      );

  // ── App Reports ───────────────────────────────────────────────────────────

  Future<PageResult<AdminAppReportTopicSummary>> getAppReportTopicSummaries({
    int page = 0,
    int size = 50,
  }) =>
      _api.get(
        '/v1/admin/reports/app/summary',
        query: {'pageNumber': page, 'pageSize': size},
        parse: (d) =>
            PageResult.fromJson(d, AdminAppReportTopicSummary.fromJson),
      );

  Future<PageResult<AdminAppReport>> getAppReports({
    String? topic,
    String? status,
    int page = 0,
    int size = 50,
  }) =>
      _api.get(
        '/v1/admin/reports/app',
        query: {
          'pageNumber': page,
          'pageSize': size,
          if (topic != null && topic.isNotEmpty) 'topic': topic,
          if (status != null && status.isNotEmpty) 'status': status,
        },
        parse: (d) => PageResult.fromJson(d, AdminAppReport.fromJson),
      );

  Future<void> updateAppReportStatus(String reportId, String status) =>
      _api.patch(
        '/v1/admin/reports/app/$reportId/status',
        body: {'status': status},
        parse: ignoreData,
      );

  // ── Reviews ───────────────────────────────────────────────────────────────

  Future<PageResult<AdminReview>> getReviews({
    int page = 0,
    int size = 50,
    String? keyword,
    bool? hidden,
  }) =>
      _api.get(
        ApiEndpoints.adminReviews,
        query: {
          'pageNumber': page,
          'pageSize': size,
          if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
          if (hidden != null) 'hidden': hidden,
        },
        parse: (d) => PageResult.fromJson(d, AdminReview.fromJson),
      );

  Future<void> hideReview(String id) =>
      _api.patch('${ApiEndpoints.adminReviews}/$id/hide', parse: ignoreData);

  Future<void> unhideReview(String id) =>
      _api.patch('${ApiEndpoints.adminReviews}/$id/unhide', parse: ignoreData);

  Future<void> deleteReview(String id) =>
      _api.delete('${ApiEndpoints.adminReviews}/$id', parse: ignoreData);

  // ── Bookings / Refunds / Fees ─────────────────────────────────────────────

  Future<PageResult<AdminRefundRequest>> getRefundRequests({
    int page = 0,
    int size = 50,
  }) =>
      _api.get(
        '/v1/bookings/admin/refunds',
        query: {'pageNumber': page, 'pageSize': size},
        parse: (d) => PageResult.fromJson(d, AdminRefundRequest.fromJson),
      );

  Future<void> completeRefund(
    String bookingId, {
    double? additionalDeduction,
  }) =>
      _api.patch(
        '/v1/bookings/$bookingId/refund',
        body: {
          if (additionalDeduction != null)
            'additionalDeduction': additionalDeduction,
        },
        parse: ignoreData,
      );

  Future<void> markBookingFeePaid(String bookingId) => _api.patch(
        ApiEndpoints.bookingFeePaid(bookingId),
        parse: ignoreData,
      );

  // ── Promotional Notifications ─────────────────────────────────────────────

  Future<int> sendPromotionalNotification({
    required String title,
    required String message,
    required String type,
    required String audience,
    String? recipientId,
    DateTime? scheduledAt,
    String recurrence = 'NONE',
  }) =>
      _api.post(
        '/v1/admin/notifications/promotional',
        body: {
          'title': title,
          'message': message,
          'type': type,
          'audience': audience,
          'recurrence': recurrence,
          if (recipientId != null && recipientId.trim().isNotEmpty)
            'recipientId': recipientId.trim(),
          if (scheduledAt != null)
            'scheduledAt': scheduledAt.toUtc().toIso8601String(),
        },
        parse: (d) => (d as num?)?.toInt() ?? 0,
      );

  Future<PageResult<AdminBroadcast>> getBroadcasts({
    String? status,
    int page = 0,
    int size = 30,
  }) =>
      _api.get(
        '/v1/admin/notifications/broadcasts',
        query: {
          'pageNumber': page,
          'pageSize': size,
          if (status != null && status.isNotEmpty) 'status': status,
        },
        parse: (d) => PageResult.fromJson(d, AdminBroadcast.fromJson),
      );

  Future<void> stopBroadcast(String broadcastId) => _api.patch(
        '/v1/admin/notifications/broadcasts/$broadcastId/stop',
        parse: ignoreData,
      );

  // ── Amenities ─────────────────────────────────────────────────────────────

  Future<PageResult<Amenity>> getAmenities({
    int page = 0,
    int size = 50,
    String? search,
  }) =>
      _api.get(
        ApiEndpoints.amenities,
        query: {
          'pageNumber': page,
          'pageSize': size,
          if (search != null && search.isNotEmpty) 'search': search,
        },
        parse: (d) => PageResult.fromJson(d, AmenityModel.fromJson),
      );

  Future<void> createAmenity({
    required String name,
    String? description,
    String? iconUrl,
    bool featured = false,
    bool active = true,
  }) =>
      _api.post(
        ApiEndpoints.amenities,
        query: {
          'name': name,
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          if (iconUrl != null && iconUrl.trim().isNotEmpty)
            'iconUrl': iconUrl.trim(),
          'featured': featured,
          'active': active,
        },
        parse: ignoreData,
      );

  Future<void> updateAmenity(
    String id, {
    required String name,
    String? description,
    String? iconUrl,
    bool? featured,
    bool? active,
  }) =>
      _api.patch(
        '${ApiEndpoints.amenities}/$id',
        query: {
          'id': id,
          'name': name,
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          if (iconUrl != null && iconUrl.trim().isNotEmpty)
            'iconUrl': iconUrl.trim(),
          if (featured != null) 'featured': featured,
          if (active != null) 'active': active,
        },
        parse: ignoreData,
      );

  Future<void> deleteAmenity(String id) => _api.delete(
        '${ApiEndpoints.amenities}/$id',
        query: {'id': id},
        parse: ignoreData,
      );

  Future<void> toggleAmenityFeatured(String id) => _api.patch(
        '${ApiEndpoints.amenities}/$id/toggle-featured',
        parse: ignoreData,
      );

  Future<void> toggleAmenityActive(String id) => _api.patch(
        '${ApiEndpoints.amenities}/$id/toggle-active',
        parse: ignoreData,
      );

  // ── Settlements (Khalti manual payouts & refunds) ────────────────────────

  Future<PageResult<AdminSettlement>> getSettlements({
    bool pendingOnly = true,
    int page = 0,
    int size = 50,
  }) =>
      _api.get(
        ApiEndpoints.adminSettlements,
        query: {
          'pendingOnly': pendingOnly,
          'pageNumber': page,
          'pageSize': size,
        },
        parse: (d) => PageResult.fromJson(d, BookingModel.adminSettlementFromJson),
      );

  Future<AdminSettlement> markGuestRefundTransferred(
    String bookingId, {
    String? reference,
    String? note,
  }) =>
      _api.patch(
        ApiEndpoints.adminRefundTransferred(bookingId),
        body: {
          if (reference != null && reference.trim().isNotEmpty)
            'reference': reference.trim(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
        parse: BookingModel.adminSettlementFromJson,
      );

  Future<AdminSettlement> markHostPayoutTransferred(
    String bookingId, {
    String? reference,
    String? note,
  }) =>
      _api.patch(
        ApiEndpoints.adminHostPayoutTransferred(bookingId),
        body: {
          if (reference != null && reference.trim().isNotEmpty)
            'reference': reference.trim(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
        parse: BookingModel.adminSettlementFromJson,
      );
}
