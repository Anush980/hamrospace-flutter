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
  static String bookingReject(String id) => '/v1/bookings/$id/reject'; // host
  static String bookingComplete(String id) =>
      '/v1/bookings/$id/complete'; // host
  static String bookingPaymentInitiate(String id) =>
      '/v1/bookings/$id/payments/initiate';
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

  // Amenities
  static const amenities = '/v1/amenities';

  // Admin (not wired into the mobile app yet)
  static const adminUsers = '/v1/admin/users';
  static const adminListings = '/v1/admin/listings';
  static const adminReviews = '/v1/admin/reviews';
}
