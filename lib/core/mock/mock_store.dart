import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/amenity/domain/entities/amenity.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';
import 'package:hamrospace/features/booking/domain/entities/booking.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/review/domain/entities/review.dart';

/// In-memory mock backend. Swap to real API with --dart-define=USE_MOCK_API=false.
class MockStore {
  MockStore._();
  static final MockStore instance = MockStore._();

  AuthUser? currentUser;

  final List<Amenity> amenities = const [
    Amenity(id: 'a1', name: 'WiFi', iconUrl: 'wifi', featured: true),
    Amenity(id: 'a2', name: 'Parking', iconUrl: 'parking', featured: true),
    Amenity(id: 'a3', name: 'Water 24/7', iconUrl: 'water'),
    Amenity(id: 'a4', name: 'Security', iconUrl: 'security', featured: true),
    Amenity(id: 'a5', name: 'Kitchen', iconUrl: 'kitchen'),
    Amenity(id: 'a6', name: 'Balcony', iconUrl: 'balcony'),
  ];

  late final List<ListingDetail> listings = _seedListings();
  final List<BookingDetail> bookings = [];
  final List<Review> reviews = _seedReviews();

  /// Saved listing IDs for the signed-in mock user, newest first.
  final List<String> savedListingIds = [];

  static const demoUser = AuthUser(
    email: 'user@hamrospace.com',
    fullName: 'Anush Shrestha',
    role: UserRole.user,
    emailVerified: true,
  );
  static const demoAdmin = AuthUser(
    email: 'admin@hamrospace.com',
    fullName: 'HamroSpace Admin',
    role: UserRole.admin,
    emailVerified: true,
  );

  AuthSession _session(AuthUser user) {
    currentUser = user;
    return AuthSession(
      accessToken: 'mock-access-${user.email}',
      refreshToken: 'mock-refresh-${user.email}',
      user: user,
    );
  }

  /// Demo: the user entered the correct OTP.
  void markVerified() {
    final u = currentUser;
    if (u != null) currentUser = u.copyWith(emailVerified: true);
  }

  Result<AuthSession> login(String email, String password) {
    final e = email.trim().toLowerCase();
    if (e == demoAdmin.email) return Success(_session(demoAdmin));
    if (e.isNotEmpty) {
      return Success(_session(AuthUser(
        email: e,
        fullName: e == demoUser.email ? demoUser.fullName : _nameFromEmail(e),
        role: UserRole.user,
        emailVerified: true,
      )));
    }
    return const Err(Failure(
        type: FailureType.unauthorized, message: 'Invalid credentials'));
  }

  Result<AuthSession> register(String fullName, String email) {
    return Success(_session(AuthUser(
      email: email.trim().toLowerCase(),
      fullName: fullName.trim(),
      role: UserRole.user,
      emailVerified: false,
    )));
  }

  void logout() => currentUser = null;

  UserProfile profileFor(AuthUser user) => UserProfile(
        userId: 'u-${user.email}',
        email: user.email,
        role: user.role,
        fullName: user.fullName,
        isEmailVerified: user.emailVerified,
        preferredLanguage: AppLanguage.english,
        uiTheme: UiTheme.system,
        subscriptionType: SubscriptionType.free,
        addressType: AddressType.home,
        address: 'Kathmandu, Nepal',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
        updatedAt: DateTime.now(),
      );

  List<ListingDetail> _seedListings() => [
        _l(
            'l1',
            'Sunny 2BHK in Lazimpat',
            'Bright apartment near embassy area with great sunlight, balcony, and quick access to cafes and groceries.',
            'Calm, central, and move-in ready',
            35000,
            'Lazimpat, Kathmandu',
            27.7215,
            85.3205,
            PropertyType.apartment,
            RoomType.entirePlace,
            true,
            2,
            2,
            2,
            4,
            'https://images.unsplash.com/photo-1505693416388-ac5ce068fe85?w=1200',
            'Sita Karki',
            4.8,
            24),
        _l(
            'l2',
            'Modern Studio near Patan Durbar',
            'Compact studio perfect for students or remote workers. Walkable to Patan heritage area and local eateries.',
            'Walk to heritage',
            18000,
            'Pulchowk, Lalitpur',
            27.6766,
            85.3168,
            PropertyType.room,
            RoomType.privateRoom,
            true,
            1,
            1,
            1,
            2,
            'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?w=1200',
            'Ramesh Maharjan',
            4.5,
            11),
        _l(
            'l3',
            'Family House in Bhaisepati',
            'Spacious family home with parking, garden space, and quiet neighborhood. Ideal for long-term stay.',
            'Space for the whole family',
            65000,
            'Bhaisepati, Lalitpur',
            27.6589,
            85.3051,
            PropertyType.house,
            RoomType.entirePlace,
            false,
            4,
            4,
            3,
            8,
            'https://images.unsplash.com/photo-1564013799919-ab600027ffc6?w=1200',
            'Nabin Gurung',
            4.2,
            6),
        _l(
            'l4',
            'Cozy Flat in Baneshwor',
            'Well-maintained flat close to offices, hospitals, and public transport. Includes kitchen and balcony.',
            'Everything nearby',
            28000,
            'New Baneshwor, Kathmandu',
            27.6886,
            85.3351,
            PropertyType.flat,
            RoomType.entirePlace,
            true,
            2,
            2,
            1,
            3,
            'https://images.unsplash.com/photo-1493809842364-78817add7ffb?w=1200',
            'Mina Thapa',
            4.7,
            18),
        _l(
            'l5',
            'Budget Room in Kalanki',
            'Affordable private room with shared kitchen access. Good for students and working professionals.',
            'Affordable and convenient',
            9000,
            'Kalanki, Kathmandu',
            27.6931,
            85.2815,
            PropertyType.room,
            RoomType.privateRoom,
            false,
            1,
            1,
            1,
            1,
            'https://images.unsplash.com/photo-1513694203232-719a280e022f?w=1200',
            'Bikash Rai',
            4.0,
            5),
        _l(
            'l6',
            'Premium Apartment in Jhamsikhel',
            'Stylish apartment in a lively neighborhood with restaurants, gyms, and coworking spaces nearby.',
            'Live where the city vibes',
            55000,
            'Jhamsikhel, Lalitpur',
            27.6783,
            85.3075,
            PropertyType.apartment,
            RoomType.entirePlace,
            true,
            3,
            3,
            2,
            5,
            'https://images.unsplash.com/photo-1484154218962-a197022b5858?w=1200',
            'Prakash Lama',
            4.9,
            32),
      ];

  static List<Review> _seedReviews() => [
        Review(
            id: 'r1',
            listingId: 'l1',
            authorId: 'u2',
            authorName: 'Priya S.',
            rating: 5,
            comment: 'Very clean and exactly as described.',
            createdAt: DateTime.now().subtract(const Duration(days: 12))),
        Review(
            id: 'r2',
            listingId: 'l1',
            authorId: 'u3',
            authorName: 'Aman K.',
            rating: 4,
            comment: 'Great location, host was responsive.',
            createdAt: DateTime.now().subtract(const Duration(days: 30))),
        Review(
            id: 'r3',
            listingId: 'l4',
            authorId: 'u4',
            authorName: 'Nisha T.',
            rating: 5,
            comment: 'Comfortable stay and easy commute.',
            createdAt: DateTime.now().subtract(const Duration(days: 8))),
      ];

  ListingDetail _l(
          String id,
          String title,
          String description,
          String tagline,
          num rent,
          String address,
          double lat,
          double lng,
          PropertyType propertyType,
          RoomType roomType,
          bool verified,
          int bedrooms,
          int beds,
          int bathrooms,
          int maxGuests,
          String image,
          String hostName,
          double rating,
          int reviews) =>
      ListingDetail(
        id: id,
        title: title,
        description: description,
        tagline: tagline,
        rent: rent,
        address: address,
        latitude: lat,
        longitude: lng,
        status: ListingStatus.active,
        pricingType: PricingType.perMonth,
        propertyType: propertyType,
        roomType: roomType,
        verified: verified,
        available: true,
        bedrooms: bedrooms,
        beds: beds,
        bathrooms: bathrooms.toDouble(),
        maxGuests: maxGuests,
        averageRating: rating,
        reviewCount: reviews,
        images: [
          ListingImage(
              id: '$id-img', imageUrl: image, objectKey: image, primary: true)
        ],
        amenities: amenities.take(4).toList(),
        host: ListingHost(
            userId: 'host-$id',
            email: '${hostName.toLowerCase().replaceAll(' ', '.')}@mail.com',
            fullName: hostName),
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
        updatedAt: DateTime.now().subtract(const Duration(days: 2)),
      );
}

String _nameFromEmail(String email) {
  final part = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ').trim();
  if (part.isEmpty) return 'User';
  return part
      .split(' ')
      .where((e) => e.isNotEmpty)
      .map((e) => '${e[0].toUpperCase()}${e.substring(1)}')
      .join(' ');
}
