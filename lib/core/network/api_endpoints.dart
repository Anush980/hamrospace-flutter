/// Every endpoint in the OpenAPI spec (base URL already ends in /api).
class ApiEndpoints {
  const ApiEndpoints._();

  static const health = '/v1/health';

  // Auth
  static const login = '/v1/auth/login';
  static const register = '/v1/auth/register';
  static const refreshToken = '/v1/auth/refresh-token';
  static const logout = '/v1/auth/logout';
  static const forgotPassword = '/v1/auth/forgot-password';
  static const resetPassword = '/v1/auth/reset-password';
  static const changePassword = '/v1/auth/change-password';
  static const verifyEmail = '/v1/auth/verify-email'; // ?token=
  static const resendVerification = '/v1/auth/resend-verification';

  // Profile
  static const profileMe = '/v1/profile/me';
  static const profileSummary = '/v1/profile/me/summary';
  static const profileImage =
      '/v1/profile/me/image'; // DELETE removes the photo
  static const profileImagePresign = '/v1/profile/me/image/presign';
  static const profileImageConfirm = '/v1/profile/me/image/confirm';

  // Listings
  static const listings = '/v1/listings';
  static const recommendationsHome = '/v1/recommendations/home';
  static const myListings = '/v1/listings/me';
  static const listingCreate = '/v1/listings/create';
  static String listing(String id) => '/v1/listings/$id';
  static String listingToggleActive(String id) =>
      '/v1/listings/$id/toggle-active';
  static String listingResubmit(String id) => '/v1/listings/$id/resubmit';
  static String listingImagesPresign(String id) =>
      '/v1/listings/$id/images/presign';
  static String listingImagesSync(String id) => '/v1/listings/$id/images/sync';

  // Listing metadata (public reads)
  static const listingTypes = '/v1/listing-types';
  static String listingFormConfig(String id) => '/v1/listing-types/$id/form-config';

  // Inquiries
  static const inquiries = '/v1/inquiries';
  static const myInquiries = '/v1/inquiries/me';
  static const inquiryRequests = '/v1/inquiries/requests';
  static String inquiryAccept(String id) => '/v1/inquiries/$id/accept';
  static String inquiryReject(String id) => '/v1/inquiries/$id/reject';
  static String inquiryCancel(String id) => '/v1/inquiries/$id/cancel';

  // Bookings
  static const bookingCreate = '/v1/bookings/create';
  static const myBookings = '/v1/bookings/me';
  static String booking(String id) => '/v1/bookings/$id'; // GET, PATCH (cancel)
  static String bookingConfirm(String id) => '/v1/bookings/$id/confirm';
  static String bookingCheckIn(String id) => '/v1/bookings/$id/check-in';
  static String bookingNoShow(String id) => '/v1/bookings/$id/no-show';
  static String bookingFeePaid(String id) =>
      '/v1/bookings/$id/fee-paid'; // admin
  static const bookingRequests =
      '/v1/bookings/requests'; // host: incoming requests
  static String bookingAccept(String id) => '/v1/bookings/$id/accept'; // host
  static String bookingCounterOffer(String id) => '/v1/bookings/$id/counter-offer';
  static String bookingAcceptCounter(String id) => '/v1/bookings/$id/accept-counter';
  static String bookingReject(String id) => '/v1/bookings/$id/reject'; // host
  static String bookingComplete(String id) =>
      '/v1/bookings/$id/complete'; // host
  static String bookingPaymentInitiate(String id) =>
      '/v1/bookings/$id/payments/initiate';
  static String bookingCancellationPreview(String id) =>
      '/v1/bookings/$id/cancellation-preview';
  static const adminSettlements = '/v1/bookings/admin/settlements';
  static String adminRefundTransferred(String id) =>
      '/v1/bookings/$id/admin/refund-transferred';
  static String adminHostPayoutTransferred(String id) =>
      '/v1/bookings/$id/admin/host-payout-transferred';
  static const paymentConfig = '/v1/payments/config';
  static String paymentVerify(String paymentId) =>
      '/v1/payments/$paymentId/verify';

  // Reviews
  static const reviews = '/v1/reviews';
  static String listingReviews(String listingId) =>
      '/v1/reviews/listing/$listingId';
  static String reviewImagesPresign(String bookingId) =>
      '/v1/reviews/$bookingId/images/presign';

  // Saved listings
  static const bookmarks = '/v1/bookmarks';
  static const bookmarkIds = '/v1/bookmarks/ids';
  static String bookmark(String listingId) => '/v1/bookmarks/$listingId';

  // Notifications
  static const notifications = '/v1/notifications';
  static const notificationsUnreadCount = '/v1/notifications/unread-count';
  static const notificationsReadAll = '/v1/notifications/read-all';
  static String notificationRead(String id) => '/v1/notifications/$id/read';
  static const notificationDevices = '/v1/notifications/devices';

  // ── Home services (public) ───────────────────────────────────────────────
  static const homeServices = '/v1/home-services';
  static const homeServiceCategories = '/v1/home-services/categories';
  static String homeServiceDetail(String id) => '/v1/home-services/$id';
  static String updateMyHomeService(String id) => '/v1/home-services/$id';
  static String toggleMyHomeServiceActive(String id) =>
      '/v1/home-services/$id/toggle-active';
  static const homeServiceTemplates = '/v1/home-services/templates';

  // ── Admin home services ─────────────────────────────────────────────────
  static const adminHomeServices = '/v1/admin/home-services';
  static const adminHomeServiceCategories =
      '/v1/admin/home-services/categories';
  static const adminHomeServiceTemplates = '/v1/admin/home-services/templates';
  static String adminHomeService(String id) => '/v1/admin/home-services/$id';
  static String adminHomeServiceCategory(String id) =>
      '/v1/admin/home-services/categories/$id';
  static String adminHomeServiceTemplate(String id) =>
      '/v1/admin/home-services/templates/$id';
  static String adminHomeServiceApproval(String id) =>
      '/v1/admin/home-services/$id/approval';
  static const myHomeServices = '/v1/home-services/me';
  static String homeServiceImagePresign(String id) =>
      '/v1/home-services/$id/image/presign';
  static String homeServiceImageConfirm(String id) =>
      '/v1/home-services/$id/image/confirm';
  static String homeServiceImage(String id) => '/v1/home-services/$id/image';

  // Amenities
  static const amenities = '/v1/amenities';

  // Listing Q&A
  static String listingQuestions(String id) => '/v1/listings/$id/questions';
  static String question(String id) => '/v1/questions/$id';
  static String questionReply(String id) => '/v1/questions/$id/reply';

  // Admin (not wired into the mobile app yet)
  static const adminUsers = '/v1/admin/users';
  static const adminListings = '/v1/admin/listings';
  static const adminReviews = '/v1/admin/reviews';
  static const adminListingTypes = '/v1/admin/listing-types';
  static const adminSpecifications = '/v1/admin/listing-types/specifications';
  static String adminListingType(String id) => '/v1/admin/listing-types/$id';
  static String adminListingTypeToggleActive(String id) =>
      '/v1/admin/listing-types/$id/toggle-active';
  static String adminListingTypeSpecifications(String id) =>
      '/v1/admin/listing-types/$id/specifications';
  static String adminListingTypeAmenities(String id) =>
      '/v1/admin/listing-types/$id/amenities';
  static String adminSpecification(String id) =>
      '/v1/admin/listing-types/specifications/$id';
  static String adminSpecificationToggleActive(String id) =>
      '/v1/admin/listing-types/specifications/$id/toggle-active';
  static String adminSpecificationLink(String linkId) =>
      '/v1/admin/listing-types/specification-links/$linkId';
  static String adminAmenityLink(String linkId) =>
      '/v1/admin/listing-types/amenities/$linkId';
}
