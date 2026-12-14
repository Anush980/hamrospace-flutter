import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/api_endpoints.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/features/booking/data/models/booking_model.dart';
import 'package:hamrospace/core/utils/enum_codec.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';

class BookingRemoteDataSource {
  const BookingRemoteDataSource(this._api);
  final ApiClient _api;

  Future<BookingDetail> create(BookingCreateParams p) => _api.post(
        ApiEndpoints.bookingCreate,
        body: BookingModel.createToJson(p),
        parse: BookingModel.detailFromJson,
      );

  Future<BookingDetail> getById(String id) =>
      _api.get(ApiEndpoints.booking(id), parse: BookingModel.detailFromJson);

  Future<PageResult<BookingSummary>> myBookings(BookingFilter filter, PageRequest page) => _api.get(
        ApiEndpoints.myBookings,
        query: {...BookingModel.filterToQuery(filter), ...page.toQuery()},
        parse: (d) => PageResult.fromJson(d, BookingModel.summaryFromJson),
      );

  Future<BookingDetail> cancel(String id, String reason) => _api.patch(
        ApiEndpoints.booking(id),
        body: {'cancellationReason': reason},
        parse: BookingModel.detailFromJson,
      );

  Future<BookingDetail> confirm(String id) =>
      _api.patch(ApiEndpoints.bookingConfirm(id), parse: BookingModel.detailFromJson);

  Future<BookingDetail> checkIn(String id) =>
      _api.patch(ApiEndpoints.bookingCheckIn(id), parse: BookingModel.detailFromJson);

  Future<BookingDetail> markNoShow(String id) =>
      _api.patch(ApiEndpoints.bookingNoShow(id), parse: BookingModel.detailFromJson);

  Future<PaymentInitiation> initiatePayment(String bookingId, PaymentGateway gateway) => _api.post(
        ApiEndpoints.bookingPaymentInitiate(bookingId),
        body: {'gateway': enumToApi(gateway)},
        parse: BookingModel.initiationFromJson,
      );

  Future<PaymentVerification> verifyPayment(String paymentId) =>
      _api.post(ApiEndpoints.paymentVerify(paymentId), parse: BookingModel.verificationFromJson);

  Future<PageResult<BookingSummary>> incomingRequests(PageRequest page) => _api.get(
        ApiEndpoints.bookingRequests,
        query: page.toQuery(),
        parse: (d) => PageResult.fromJson(d, BookingModel.summaryFromJson),
      );

  Future<BookingDetail> accept(String id) =>
      _api.patch(ApiEndpoints.bookingAccept(id), parse: BookingModel.detailFromJson);

  Future<BookingDetail> counterOffer(String id, num counterPrice) => _api.patch(
        ApiEndpoints.bookingCounterOffer(id),
        body: {'counterPrice': counterPrice},
        parse: BookingModel.detailFromJson,
      );

  Future<BookingDetail> acceptCounterOffer(String id) => _api.patch(
        ApiEndpoints.bookingAcceptCounter(id),
        parse: BookingModel.detailFromJson,
      );

  Future<BookingDetail> reject(String id, String reason) => _api.patch(
        ApiEndpoints.bookingReject(id),
        body: {'cancellationReason': reason},
        parse: BookingModel.detailFromJson,
      );

  Future<BookingDetail> complete(String id) =>
      _api.patch(ApiEndpoints.bookingComplete(id), parse: BookingModel.detailFromJson);

  Future<CancellationPreview> cancellationPreview(String id) => _api.get(
        ApiEndpoints.bookingCancellationPreview(id),
        parse: BookingModel.cancellationPreviewFromJson,
      );
}
