import 'dart:math';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/amenity/domain/repositories/amenity_repository.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';
import 'package:hamrospace/features/auth/domain/repositories/auth_repository.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/booking/domain/entities/booking_enums.dart';
import 'package:hamrospace/features/booking/domain/repositories/booking_repository.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/domain/repositories/listing_repository.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/domain/repositories/profile_repository.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';
import 'package:hamrospace/features/review/domain/repositories/review_repository.dart';
import 'package:hamrospace/features/saved/domain/repositories/saved_repository.dart';
import 'package:hamrospace/features/notification/domain/entities/app_notification.dart';
import 'package:hamrospace/features/notification/domain/repositories/notification_repository.dart';
import 'mock_store.dart';

PageResult<T> _page<T>(List<T> all, PageRequest req) {
  final start = req.page * req.size;
  final items =
      start >= all.length ? <T>[] : all.skip(start).take(req.size).toList();
  final totalPages = all.isEmpty ? 0 : (all.length / req.size).ceil();
  return PageResult<T>(
    items: items,
    page: req.page,
    size: req.size,
    totalElements: all.length,
    totalPages: totalPages,
    hasNext: req.page + 1 < totalPages,
    hasPrevious: req.page > 0,
  );
}

class MockAuthRepository implements AuthRepository {
  final _s = MockStore.instance;
  @override
  Future<bool> hasStoredSession() async => _s.currentUser != null;
  @override
  Future<void> clearLocalSession() async => _s.logout();
  @override
  Future<Result<AuthSession>> login(
          {required String email,
          required String password,
          bool rememberMe = false}) async =>
      _s.login(email, password);
  @override
  Future<Result<AuthSession>> register(
          {required String fullName,
          required String email,
          required String password,
          required bool termsAccepted}) async =>
      _s.register(fullName, email);
  @override
  Future<Result<void>> logout() async {
    _s.logout();
    return const Success(null);
  }

  @override
  Future<Result<void>> forgotPassword(String email) async =>
      const Success(null);
  @override
  Future<Result<void>> resetPassword(
          {required String email,
          required String token,
          required String newPassword}) async =>
      const Success(null);
  @override
  Future<Result<AuthSession>> changePassword(
      {required String currentPassword, required String newPassword}) async {
    final u = _s.currentUser;
    if (u == null) {
      return const Err(
          Failure(type: FailureType.unauthorized, message: 'Not logged in'));
    }
    return Success(AuthSession(
        accessToken: 'mock-access-${u.email}',
        refreshToken: 'mock-refresh-${u.email}',
        user: u));
  }

  @override
  Future<Result<void>> verifyEmail(String token) async {
    // Demo OTP: 123456
    if (token.trim() != '123456') {
      return const Err(Failure(
          type: FailureType.validation,
          message:
              'That code is invalid or has expired. (Mock mode: use 123456)'));
    }
    _s.markVerified();
    return const Success(null);
  }

  @override
  Future<Result<void>> resendVerification() async => const Success(null);
}

class MockProfileRepository implements ProfileRepository {
  final _s = MockStore.instance;
  AuthUser get _u => _s.currentUser ?? MockStore.demoUser;
  @override
  Future<Result<UserProfile>> getMyProfile() async =>
      Success(_s.profileFor(_u));
  @override
  Future<Result<UserProfileSummary>> getMySummary() async {
    final p = _s.profileFor(_u);
    return Success(UserProfileSummary(
        userId: p.userId,
        email: p.email,
        role: p.role,
        fullName: p.fullName,
        profileImageUrl: p.profileImageUrl,
        uiTheme: p.uiTheme));
  }

  @override
  Future<Result<UserProfile>> updateProfile(ProfileUpdateParams params) async {
    final p = _s.profileFor(_u);
    return Success(UserProfile(
        userId: p.userId,
        email: p.email,
        role: p.role,
        fullName: params.fullName ?? p.fullName,
        phoneNumber: params.phoneNumber ?? p.phoneNumber,
        address: params.address ?? p.address,
        profileImageUrl: params.profileImageUrl ?? p.profileImageUrl,
        bio: params.bio ?? p.bio,
        subscriptionType: p.subscriptionType,
        uiTheme: params.uiTheme ?? p.uiTheme,
        isEmailVerified: p.isEmailVerified,
        createdAt: p.createdAt,
        updatedAt: DateTime.now()));
  }

  @override
  Future<Result<UserProfile>> uploadProfileImage(String filePath) async =>
      getMyProfile();
  @override
  Future<Result<UserProfile>> removeProfileImage() async => getMyProfile();
}

class MockListingRepository implements ListingRepository {
  final _s = MockStore.instance;
  @override
  Future<Result<PageResult<ListingSummary>>> search(
      ListingFilter filter, PageRequest page) async {
    var items = _s.listings.where((l) => l.available).toList();
    if (filter.keyword != null && filter.keyword!.isNotEmpty) {
      final k = filter.keyword!.toLowerCase();
      items = items
          .where((l) =>
              l.title.toLowerCase().contains(k) ||
              l.address.toLowerCase().contains(k) ||
              l.description.toLowerCase().contains(k))
          .toList();
    }
    if (filter.listingTypeId != null && filter.listingTypeId!.isNotEmpty) {
      items = items.where((l) => l.listingType?.id == filter.listingTypeId).toList();
    } else if (filter.propertyType != null) {
      items = items.where((l) => l.propertyType == filter.propertyType).toList();
    }
    if (filter.purpose != null) {
      items = items.where((l) => l.purpose == filter.purpose).toList();
    }
    if (filter.bookingMode != null) {
      items = items.where((l) => l.bookingMode == filter.bookingMode).toList();
    }
    if (filter.verifiedOnly == true) {
      items = items.where((l) => l.verified).toList();
    }
    if (filter.minPrice != null) {
      items = items.where((l) => l.rent >= filter.minPrice!).toList();
    }
    if (filter.maxPrice != null) {
      items = items.where((l) => l.rent <= filter.maxPrice!).toList();
    }
    if (filter.amenityIds.isNotEmpty) {
      items = items
          .where((l) => filter.amenityIds
              .every((id) => l.amenities.any((a) => a.id == id)))
          .toList();
    }
    if (filter.latitude != null &&
        filter.longitude != null &&
        filter.radiusKm != null) {
      items = items
          .where((l) =>
              _distKm(filter.latitude!, filter.longitude!, l.latitude,
                  l.longitude) <=
              filter.radiusKm!)
          .toList();
    }
    return Success(_page(items.map((e) => e.toSummary()).toList(), page));
  }

  @override
  Future<Result<PageResult<ListingSummary>>> myListings(
          ListingFilter filter, PageRequest page) async =>
      Success(
          _page(_s.listings.take(2).map((e) => e.toSummary()).toList(), page));
  @override
  Future<Result<ListingDetail>> getById(String id) async {
    final l =
        _s.listings.where((e) => e.id == id).cast<ListingDetail?>().firstOrNull;
    if (l == null) {
      return const Err(
          Failure(type: FailureType.notFound, message: 'Listing not found'));
    }
    return Success(l);
  }

  @override
  Future<Result<ListingDetail>> create(ListingCreateParams params) async {
    final l = ListingDetail(
        id: 'l${_s.listings.length + 1}',
        title: params.title,
        description: params.description,
        tagline: params.tagline,
        rent: params.rent,
        deposit: params.deposit,
        address: params.address,
        latitude: params.latitude,
        longitude: params.longitude,
        status: ListingStatus.pending,
        pricingType: params.pricingType,
        propertyType: params.propertyType ?? PropertyType.room,
        roomType: params.roomType ?? RoomType.entirePlace,
        purpose: params.purpose ?? ListingPurpose.forRent,
        bookingMode: params.bookingMode,
        maxGuests: params.maxGuests,
        bedrooms: params.bedrooms,
        beds: params.beds,
        bathrooms: params.bathrooms,
        areaSqFt: params.areaSqFt,
        availableFrom: params.availableFrom,
        minStayMonths: params.minStayMonths,
        houseRules: params.houseRules,
        amenities: const [],
        images: const [],
        host: ListingHost(
            userId: 'me',
            email: _s.currentUser?.email ?? 'me@mail.com',
            fullName: _s.currentUser?.fullName),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now());
    _s.listings.insert(0, l);
    return Success(l);
  }

  @override
  Future<Result<ListingDetail>> update(
          String id, ListingUpdateParams params) async =>
      getById(id);
  @override
  Future<Result<void>> delete(String id) async {
    _s.listings.removeWhere((e) => e.id == id);
    return const Success(null);
  }

  @override
  Future<Result<ListingSummary>> toggleActive(String id) async {
    final r = await getById(id);
    return r.fold(Err.new, (l) => Success(l.toSummary()));
  }

  @override
  Future<Result<ListingDetail>> resubmit(String id) async => getById(id);
  @override
  Future<Result<List<ListingImage>>> uploadImages(
      String listingId, List<String> filePaths) async {
    final keys = await uploadImageFiles(listingId, filePaths);
    switch (keys) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final data):
        return syncImages(listingId, data);
    }
  }

  @override
  Future<Result<List<String>>> uploadImageFiles(
      String listingId, List<String> filePaths) async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return Success([
      for (var n = 0; n < filePaths.length; n++) 'mock/$listingId/$stamp-$n',
    ]);
  }

  @override
  Future<Result<List<ListingImage>>> syncImages(
      String listingId, List<String> objectKeys) async {
    final i = _s.listings.indexWhere((e) => e.id == listingId);
    final existing = i >= 0 ? _s.listings[i] : null;
    final byKey = {
      for (final img in existing?.images ?? const <ListingImage>[])
        if (img.objectKey != null) img.objectKey!: img,
    };
    final images = <ListingImage>[
      for (var n = 0; n < objectKeys.length; n++)
        byKey[objectKeys[n]] ??
            ListingImage(
              id: '$listingId-$n',
              imageUrl:
                  'https://picsum.photos/seed/${Uri.encodeComponent(objectKeys[n])}/900/700',
              objectKey: objectKeys[n],
              displayOrder: n,
              primary: n == 0,
            ),
    ];
    if (i >= 0) {
      final l = _s.listings[i];
      _s.listings[i] = ListingDetail(
        id: l.id,
        title: l.title,
        description: l.description,
        rent: l.rent,
        address: l.address,
        latitude: l.latitude,
        longitude: l.longitude,
        status: l.status,
        pricingType: l.pricingType,
        propertyType: l.propertyType,
        roomType: l.roomType,
        slug: l.slug,
        tagline: l.tagline,
        deposit: l.deposit,
        verified: l.verified,
        maxGuests: l.maxGuests,
        bedrooms: l.bedrooms,
        beds: l.beds,
        bathrooms: l.bathrooms,
        areaSqFt: l.areaSqFt,
        availableFrom: l.availableFrom,
        minStayMonths: l.minStayMonths,
        available: l.available,
        averageRating: l.averageRating,
        reviewCount: l.reviewCount,
        houseRules: l.houseRules,
        images: images,
        coverImageUrl: images.isEmpty ? null : images.first.imageUrl,
        amenities: l.amenities,
        host: l.host,
        createdAt: l.createdAt,
        updatedAt: DateTime.now(),
      );
    }
    return Success(images);
  }
}

class MockAmenityRepository implements AmenityRepository {
  final _s = MockStore.instance;
  @override
  Future<Result<PageResult<Amenity>>> getAmenities(
          AmenityFilter filter, PageRequest page) async =>
      Success(_page(_s.amenities, page));
}

class MockBookingRepository implements BookingRepository {
  final _s = MockStore.instance;

  /// Demo host: 15 seconds after a request is sent, the host "accepts" it. The guest then has
  /// 24 hours to pay the booking fee (Khalti), which unlocks the exact address.
  void _simulateHost() {
    final now = DateTime.now();
    for (var i = 0; i < _s.bookings.length; i++) {
      final b = _s.bookings[i];
      if (b.status == BookingStatus.requested &&
          b.createdAt != null &&
          now.difference(b.createdAt!) > const Duration(seconds: 15)) {
        _s.bookings[i] = b.copyWith(
            status: BookingStatus.accepted,
            acceptedAt: now,
            paymentDueAt: now.add(const Duration(hours: 24)));
      }
    }
  }

  BookingSummary _summary(BookingDetail b) => BookingSummary(
        id: b.id,
        listingId: b.listingId,
        listingTitle: b.listingTitle,
        listingAddress: b.listingAddress,
        listingLatitude: b.listingLatitude,
        listingLongitude: b.listingLongitude,
        status: b.status,
        bookingFeeStatus: b.bookingFeeStatus,
        monthlyRent: b.monthlyRent,
        bookingFeeAmount: b.bookingFeeAmount,
        moveInDate: b.moveInDate,
        checkedInAt: b.checkedInAt,
        createdAt: b.createdAt,
        paymentMethod: b.paymentMethod,
        ownerName: b.ownerName,
        ownerPhone: b.ownerPhone,
        ownerWhatsapp: b.ownerWhatsapp,
        pricingType: b.pricingType,
        totalPrice: b.totalPrice,
        amountDueAtCheckIn: b.amountDueAtCheckIn,
        numberOfNights: b.numberOfNights,
        bookingFeePaidAt: b.bookingFeePaidAt,
      );

  Future<Result<BookingDetail>> _update(
      String id, BookingDetail Function(BookingDetail b) change) async {
    final i = _s.bookings.indexWhere((e) => e.id == id);
    if (i < 0) {
      return const Err(
          Failure(type: FailureType.notFound, message: 'Booking not found'));
    }
    _s.bookings[i] = change(_s.bookings[i]);
    return Success(_s.bookings[i]);
  }

  @override
  Future<Result<BookingDetail>> create(BookingCreateParams params) async {
    final listing = _s.listings
        .where((l) => l.id == params.listingId)
        .cast<ListingDetail?>()
        .firstOrNull;
    final rent = listing?.rent ?? 0;
    final fee = rent * 0.1;
    final b = BookingDetail(
      id: 'b${_s.bookings.length + 1}',
      listingId: params.listingId,
      listingTitle: listing?.title ?? 'Listing',
      listingAddress: listing?.address,
      listingLatitude: listing?.latitude,
      listingLongitude: listing?.longitude,
      monthlyRent: rent,
      bookingFeeAmount: fee,
      guestId: _s.currentUser?.email ?? 'guest',
      guestName: _s.currentUser?.fullName,
      guestEmail: _s.currentUser?.email,
      numberOfGuests: params.numberOfGuests,
      moveInDate: params.moveInDate,
      status: BookingStatus.requested,
      bookingFeeStatus: BookingFeeStatus.pending,
      notes: params.notes,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      ownerName: listing?.host?.fullName ?? 'Host',
      ownerPhone: '9800000000',
      pricingType: listing?.pricingType,
      totalPrice: rent,
      platformFeeAmount: fee,
      amountDueAtCheckIn: rent - fee,
      numberOfNights: params.numberOfNights,
      houseRulesAccepted: params.houseRulesAccepted,
    );
    _s.bookings.insert(0, b);
    return Success(b);
  }

  @override
  Future<Result<BookingDetail>> getById(String id) async {
    _simulateHost();
    final b =
        _s.bookings.where((e) => e.id == id).cast<BookingDetail?>().firstOrNull;
    if (b == null) {
      return const Err(
          Failure(type: FailureType.notFound, message: 'Booking not found'));
    }
    return Success(b);
  }

  @override
  Future<Result<PageResult<BookingSummary>>> myBookings(
      BookingFilter filter, PageRequest page) async {
    _simulateHost();
    return Success(_page(_s.bookings.map(_summary).toList(), page));
  }

  @override
  Future<Result<BookingDetail>> cancel(String id, String reason) => _update(
      id,
      (b) => b.copyWith(
          status: BookingStatus.cancelled,
          cancellationReason: reason,
          cancelledAt: DateTime.now()));

  @override
  Future<Result<PaymentInitiation>> initiatePayment(
      String bookingId, PaymentGateway gateway) async {
    final b = _s.bookings
        .where((e) => e.id == bookingId)
        .cast<BookingDetail?>()
        .firstOrNull;
    if (b == null) {
      return const Err(
          Failure(type: FailureType.notFound, message: 'Booking not found'));
    }
    return Success(PaymentInitiation(
      paymentId: 'pay-$bookingId',
      bookingId: bookingId,
      gateway: gateway,
      status: PaymentStatus.initiated,
      amount: b.bookingFeeAmount,
      currency: 'NPR',
      redirectUrl:
          null, // mock mode: the app shows a fake gateway dialog instead
      expiresAt: DateTime.now().add(const Duration(minutes: 30)),
    ));
  }

  @override
  Future<Result<PaymentVerification>> verifyPayment(String paymentId) async {
    final id = paymentId.replaceFirst('pay-', '');
    final updated = await _update(
        id,
        (b) => b.copyWith(
              status: BookingStatus.paid,
              bookingFeeStatus: BookingFeeStatus.paid,
              bookingFeePaidAt: DateTime.now(),
              paymentMethod: PaymentMethod.khalti,
            ));
    return updated.fold<Result<PaymentVerification>>(
      (f) => Err(f),
      (b) => Success(PaymentVerification(
        paymentId: paymentId,
        bookingId: b.id,
        status: PaymentStatus.success,
        bookingStatus: b.status,
        bookingFeeStatus: b.bookingFeeStatus,
        amount: b.bookingFeeAmount,
        currency: 'NPR',
        gatewayReference: 'MOCK-${b.id}',
        paidAt: DateTime.now(),
        message: 'Payment successful',
      )),
    );
  }

  // Host side. Mock host requests are the guest's own bookings, so every action can be tried.
  @override
  Future<Result<PageResult<BookingSummary>>> incomingRequests(
      PageRequest page) async {
    _simulateHost();
    return Success(_page(_s.bookings.map(_summary).toList(), page));
  }

  @override
  Future<Result<BookingDetail>> accept(String id) => _update(
      id,
      (b) => b.copyWith(
            status: BookingStatus.accepted,
            acceptedAt: DateTime.now(),
            paymentDueAt: DateTime.now().add(const Duration(hours: 24)),
          ));

  @override
  Future<Result<BookingDetail>> counterOffer(String id, num counterPrice) =>
      _update(id, (b) => b);

  @override
  Future<Result<BookingDetail>> acceptCounterOffer(String id) => _update(
      id,
      (b) => b.copyWith(
            status: BookingStatus.accepted,
            acceptedAt: DateTime.now(),
            paymentDueAt: DateTime.now().add(const Duration(hours: 24)),
          ));

  @override
  Future<Result<BookingDetail>> reject(String id, String reason) => _update(
      id,
      (b) => b.copyWith(
          status: BookingStatus.rejected,
          cancellationReason: reason,
          cancelledAt: DateTime.now()));

  @override
  Future<Result<BookingDetail>> confirm(String id) =>
      _update(id, (b) => b.copyWith(status: BookingStatus.confirmed));

  @override
  Future<Result<BookingDetail>> checkIn(String id) => _update(
      id,
      (b) => b.copyWith(
          status: BookingStatus.checkedIn, checkedInAt: DateTime.now()));

  @override
  Future<Result<BookingDetail>> markNoShow(String id) =>
      _update(id, (b) => b.copyWith(status: BookingStatus.noShow));

  @override
  Future<Result<BookingDetail>> complete(String id) => _update(
      id, (b) => b.copyWith(status: BookingStatus.completed, canReview: true));

  @override
  Future<Result<CancellationPreview>> cancellationPreview(String id) async {
    return const Success(CancellationPreview(
      paidOnline: false,
      paidAmount: 0,
      guestRefundAmount: 0,
      hostPayoutAmount: 0,
      refundPercent: 0,
      policyCode: 'NO_ONLINE_PAYMENT',
      message: 'No online payment was made for this booking.',
    ));
  }
}

class MockReviewRepository implements ReviewRepository {
  final _s = MockStore.instance;
  @override
  Future<Result<List<String>>> uploadImages(
          String bookingId, List<String> filePaths) async =>
      Success(
          [for (var i = 0; i < filePaths.length; i++) 'mock/$bookingId/$i']);

  @override
  Future<Result<Review>> create(ReviewCreateParams params) async {
    final r = Review(
        id: 'r${_s.reviews.length + 1}',
        listingId: params.listingId,
        authorId: _s.currentUser?.email ?? 'u',
        authorName: _s.currentUser?.fullName,
        rating: params.rating,
        comment: params.comment,
        createdAt: DateTime.now(),
        imageUrls: [
          for (final k in params.imageObjectKeys)
            'https://picsum.photos/seed/$k/600/450'
        ]);
    _s.reviews.insert(0, r);
    return Success(r);
  }

  @override
  Future<Result<PageResult<Review>>> forListing(
      String listingId, PageRequest page) async {
    final items = _s.reviews.where((r) => r.listingId == listingId).toList();
    return Success(_page(items, page));
  }
}

class MockSavedRepository implements SavedRepository {
  final _s = MockStore.instance;

  @override
  Future<Result<PageResult<ListingSummary>>> getSaved(PageRequest page) async {
    final items = <ListingSummary>[];
    for (final id in _s.savedListingIds) {
      final listing = _s.listings.where((l) => l.id == id).firstOrNull;
      if (listing != null) items.add(listing.toSummary());
    }
    return Success(_page(items, page));
  }

  @override
  Future<Result<List<String>>> getSavedIds() async =>
      Success(List<String>.unmodifiable(_s.savedListingIds));

  @override
  Future<Result<void>> add(String listingId) async {
    final listing = _s.listings.where((l) => l.id == listingId).firstOrNull;
    if (listing == null) {
      return const Err(
          Failure(type: FailureType.notFound, message: 'Listing not found'));
    }
    _s.savedListingIds.remove(listingId);
    _s.savedListingIds.insert(0, listingId);
    return const Success(null);
  }

  @override
  Future<Result<void>> remove(String listingId) async {
    _s.savedListingIds.remove(listingId);
    return const Success(null);
  }
}

double _distKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  final dLat = _deg(lat2 - lat1);
  final dLon = _deg(lon2 - lon1);
  final a = sin(dLat / 2) * sin(dLat / 2) +
      cos(_deg(lat1)) * cos(_deg(lat2)) * sin(dLon / 2) * sin(dLon / 2);
  return r * 2 * atan2(sqrt(a), sqrt(1 - a));
}

double _deg(double d) => d * pi / 180;

class MockNotificationRepository implements NotificationRepository {
  final List<AppNotification> _items = [
    AppNotification(
      id: 'n1',
      category: NotificationCategory.important,
      type: NotificationType.bookingConfirmed,
      title: 'Booking confirmed',
      message: 'Your booking for a demo room has been confirmed.',
      referenceType: 'BOOKING',
      referenceId: 'b1',
      read: false,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    AppNotification(
      id: 'n2',
      category: NotificationCategory.promotional,
      type: NotificationType.promotion,
      title: 'Welcome to HamroSpace',
      message: 'Discover verified places near you.',
      read: true,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  @override
  Future<Result<PageResult<AppNotification>>> getNotifications({
    NotificationCategory? category,
    PageRequest page = const PageRequest(),
  }) async {
    final filtered = category == null
        ? _items
        : _items.where((n) => n.category == category).toList();
    return Success(_page(filtered, page));
  }

  @override
  Future<Result<int>> getUnreadCount() async =>
      Success(_items.where((n) => !n.read).length);

  @override
  Future<Result<void>> markAsRead(String id) async {
    final i = _items.indexWhere((n) => n.id == id);
    if (i >= 0) {
      _items[i] = _items[i].copyWith(read: true, readAt: DateTime.now());
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> markAllAsRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(read: true, readAt: DateTime.now());
    }
    return const Success(null);
  }

  @override
  Future<Result<PageResult<AppNotification>>> getPublicNotifications({
    PageRequest page = const PageRequest(),
  }) async {
    final promos = _items
        .where((n) => n.category == NotificationCategory.promotional)
        .toList();
    return Success(_page(promos, page));
  }
}
