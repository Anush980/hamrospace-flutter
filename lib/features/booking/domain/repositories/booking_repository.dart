import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';

abstract interface class BookingRepository {
  // Guest
  Future<Result<BookingDetail>> create(BookingCreateParams params);
  Future<Result<BookingDetail>> getById(String id);
  Future<Result<PageResult<BookingSummary>>> myBookings(BookingFilter filter, PageRequest page);
  Future<Result<BookingDetail>> cancel(String id, String reason);

  /// Pay the booking fee: returns a gateway page to open ([PaymentInitiation.redirectUrl]).
  Future<Result<PaymentInitiation>> initiatePayment(String bookingId, PaymentGateway gateway);
  Future<Result<PaymentVerification>> verifyPayment(String paymentId);

  // Host
  Future<Result<PageResult<BookingSummary>>> incomingRequests(PageRequest page);
  Future<Result<BookingDetail>> accept(String id);
  Future<Result<BookingDetail>> counterOffer(String id, num counterPrice);
  Future<Result<BookingDetail>> acceptCounterOffer(String id);
  Future<Result<BookingDetail>> reject(String id, String reason);
  Future<Result<BookingDetail>> confirm(String id);
  Future<Result<BookingDetail>> checkIn(String id);
  Future<Result<BookingDetail>> markNoShow(String id);
  Future<Result<BookingDetail>> complete(String id);
  Future<Result<CancellationPreview>> cancellationPreview(String id);
}
