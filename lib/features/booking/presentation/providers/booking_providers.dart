import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/pagination/paged_notifier.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/booking/data/datasources/booking_remote_data_source.dart';
import 'package:hamrospace/features/booking/data/repositories/booking_repository_impl.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/repositories/booking_repository.dart';
import 'package:hamrospace/features/booking/domain/usecases/booking_usecases.dart';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  if (AppConfig.useMockApi) return MockBookingRepository();
  return BookingRepositoryImpl(BookingRemoteDataSource(ref.watch(apiClientProvider)));
});

final createBookingProvider = Provider((ref) => CreateBooking(ref.watch(bookingRepositoryProvider)));
final getBookingProvider = Provider((ref) => GetBooking(ref.watch(bookingRepositoryProvider)));
final getMyBookingsProvider = Provider((ref) => GetMyBookings(ref.watch(bookingRepositoryProvider)));
final cancelBookingProvider = Provider((ref) => CancelBooking(ref.watch(bookingRepositoryProvider)));
final confirmBookingProvider =
    Provider((ref) => ConfirmBooking(ref.watch(bookingRepositoryProvider)));
final checkInGuestProvider = Provider((ref) => CheckInGuest(ref.watch(bookingRepositoryProvider)));
final initiateBookingPaymentProvider =
    Provider((ref) => InitiateBookingPayment(ref.watch(bookingRepositoryProvider)));
final verifyPaymentProvider = Provider((ref) => VerifyPayment(ref.watch(bookingRepositoryProvider)));
final getIncomingRequestsProvider =
    Provider((ref) => GetIncomingRequests(ref.watch(bookingRepositoryProvider)));
final acceptBookingProvider = Provider((ref) => AcceptBooking(ref.watch(bookingRepositoryProvider)));
final counterOfferBookingProvider =
    Provider((ref) => CounterOfferBooking(ref.watch(bookingRepositoryProvider)));
final acceptCounterOfferBookingProvider =
    Provider((ref) => AcceptCounterOfferBooking(ref.watch(bookingRepositoryProvider)));
final rejectBookingProvider = Provider((ref) => RejectBooking(ref.watch(bookingRepositoryProvider)));
final completeBookingProvider = Provider((ref) => CompleteBooking(ref.watch(bookingRepositoryProvider)));
final markNoShowProvider = Provider((ref) => MarkNoShow(ref.watch(bookingRepositoryProvider)));

/// "My bookings" list. Resets when the logged-in user changes.
class MyBookingsNotifier extends PagedNotifier<BookingSummary> {
  @override
  PagedState<BookingSummary> build() {
    ref.watch(currentUserKeyProvider);
    return super.build();
  }

  @override
  Future<Result<PageResult<BookingSummary>>> fetchPage(int page) =>
      ref.read(getMyBookingsProvider)(
        page: PageRequest(page: page, size: AppConfig.defaultPageSize),
      );
}

final myBookingsProvider =
    NotifierProvider<MyBookingsNotifier, PagedState<BookingSummary>>(MyBookingsNotifier.new);

/// Detail screen data, keyed by booking id.
final bookingDetailProvider = FutureProvider.autoDispose.family<BookingDetail, String>((ref, id) async {
  final result = await ref.watch(getBookingProvider)(id);
  return result.fold((f) => throw f, (b) => b);
});

/// Host: booking requests for my listings. Resets when the user changes.
class IncomingRequestsNotifier extends PagedNotifier<BookingSummary> {
  @override
  PagedState<BookingSummary> build() {
    ref.watch(currentUserKeyProvider);
    return super.build();
  }

  @override
  Future<Result<PageResult<BookingSummary>>> fetchPage(int page) =>
      ref.read(getIncomingRequestsProvider)(
        page: PageRequest(page: page, size: AppConfig.defaultPageSize),
      );
}

final incomingRequestsProvider =
    NotifierProvider<IncomingRequestsNotifier, PagedState<BookingSummary>>(IncomingRequestsNotifier.new);

/// Incremented when bookings tab is tapped/re-tapped to trigger a refresh.
final bookingsRefreshTickProvider = StateProvider<int>((ref) => 0);

final cancellationPreviewProvider = FutureProvider.autoDispose.family<CancellationPreview, String>((ref, id) async {
  final res = await ref.read(bookingRepositoryProvider).cancellationPreview(id);
  return switch (res) {
    Success(:final data) => data,
    Err(:final failure) => throw failure,
  };
});
