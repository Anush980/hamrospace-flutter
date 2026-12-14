import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/domain/repositories/booking_repository.dart';

class CreateBooking {
  const CreateBooking(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(BookingCreateParams params) => _repo.create(params);
}

class GetBooking {
  const GetBooking(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id) => _repo.getById(id);
}

class GetMyBookings {
  const GetMyBookings(this._repo);
  final BookingRepository _repo;
  Future<Result<PageResult<BookingSummary>>> call(
          {BookingFilter filter = BookingFilter.empty, PageRequest page = const PageRequest()}) =>
      _repo.myBookings(filter, page);
}

class CancelBooking {
  const CancelBooking(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id, String reason) => _repo.cancel(id, reason.trim());
}

class ConfirmBooking {
  const ConfirmBooking(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id) => _repo.confirm(id);
}

class CheckInGuest {
  const CheckInGuest(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id) => _repo.checkIn(id);
}

class MarkNoShow {
  const MarkNoShow(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id) => _repo.markNoShow(id);
}

class InitiateBookingPayment {
  const InitiateBookingPayment(this._repo);
  final BookingRepository _repo;
  Future<Result<PaymentInitiation>> call(String bookingId, PaymentGateway gateway) =>
      _repo.initiatePayment(bookingId, gateway);
}

class VerifyPayment {
  const VerifyPayment(this._repo);
  final BookingRepository _repo;
  Future<Result<PaymentVerification>> call(String paymentId) => _repo.verifyPayment(paymentId);
}

class GetIncomingRequests {
  const GetIncomingRequests(this._repo);
  final BookingRepository _repo;
  Future<Result<PageResult<BookingSummary>>> call({PageRequest page = const PageRequest()}) =>
      _repo.incomingRequests(page);
}

class AcceptBooking {
  const AcceptBooking(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id) => _repo.accept(id);
}

class CounterOfferBooking {
  const CounterOfferBooking(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id, num counterPrice) =>
      _repo.counterOffer(id, counterPrice);
}

class AcceptCounterOfferBooking {
  const AcceptCounterOfferBooking(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id) => _repo.acceptCounterOffer(id);
}

class RejectBooking {
  const RejectBooking(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id, String reason) => _repo.reject(id, reason.trim());
}

class CompleteBooking {
  const CompleteBooking(this._repo);
  final BookingRepository _repo;
  Future<Result<BookingDetail>> call(String id) => _repo.complete(id);
}
