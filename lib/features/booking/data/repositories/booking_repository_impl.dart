import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/booking/data/datasources/booking_remote_data_source.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/domain/repositories/booking_repository.dart';

class BookingRepositoryImpl implements BookingRepository {
  const BookingRepositoryImpl(this._remote);
  final BookingRemoteDataSource _remote;

  @override
  Future<Result<BookingDetail>> create(BookingCreateParams params) =>
      guard(() => _remote.create(params));

  @override
  Future<Result<BookingDetail>> getById(String id) => guard(() => _remote.getById(id));

  @override
  Future<Result<PageResult<BookingSummary>>> myBookings(BookingFilter filter, PageRequest page) =>
      guard(() => _remote.myBookings(filter, page));

  @override
  Future<Result<BookingDetail>> cancel(String id, String reason) =>
      guard(() => _remote.cancel(id, reason));

  @override
  Future<Result<BookingDetail>> confirm(String id) => guard(() => _remote.confirm(id));

  @override
  Future<Result<BookingDetail>> checkIn(String id) => guard(() => _remote.checkIn(id));

  @override
  Future<Result<BookingDetail>> markNoShow(String id) => guard(() => _remote.markNoShow(id));

  @override
  Future<Result<PaymentInitiation>> initiatePayment(String bookingId, PaymentGateway gateway) =>
      guard(() => _remote.initiatePayment(bookingId, gateway));

  @override
  Future<Result<PaymentVerification>> verifyPayment(String paymentId) =>
      guard(() => _remote.verifyPayment(paymentId));

  @override
  Future<Result<PageResult<BookingSummary>>> incomingRequests(PageRequest page) =>
      guard(() => _remote.incomingRequests(page));

  @override
  Future<Result<BookingDetail>> accept(String id) => guard(() => _remote.accept(id));

  @override
  Future<Result<BookingDetail>> counterOffer(String id, num counterPrice) =>
      guard(() => _remote.counterOffer(id, counterPrice));

  @override
  Future<Result<BookingDetail>> acceptCounterOffer(String id) =>
      guard(() => _remote.acceptCounterOffer(id));

  @override
  Future<Result<BookingDetail>> reject(String id, String reason) => guard(() => _remote.reject(id, reason));

  @override
  Future<Result<BookingDetail>> complete(String id) => guard(() => _remote.complete(id));

  @override
  Future<Result<CancellationPreview>> cancellationPreview(String id) =>
      guard(() => _remote.cancellationPreview(id));
}
