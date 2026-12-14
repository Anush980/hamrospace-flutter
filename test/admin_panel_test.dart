import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/pagination/paged_notifier.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/features/admin/data/models/admin_models.dart';
import 'package:hamrospace/features/admin/presentation/providers/admin_providers.dart';
import 'package:hamrospace/features/admin/presentation/screens/admin_screen.dart';
import 'package:hamrospace/features/auth/domain/entities/auth_session.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/home_service/presentation/providers/home_service_providers.dart';
import 'package:hamrospace/features/listing/domain/entities/listing.dart';
import 'package:hamrospace/features/listing/domain/entities/listing_enums.dart';
import 'package:hamrospace/features/listing/presentation/providers/listing_providers.dart';
import 'package:hamrospace/features/listing/presentation/screens/host_screen.dart';
import 'package:hamrospace/features/profile/domain/entities/profile_enums.dart';
import 'package:hamrospace/features/profile/domain/entities/user_profile.dart';
import 'package:hamrospace/features/profile/presentation/providers/profile_providers.dart';
import 'package:hamrospace/features/profile/presentation/screens/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthController extends AuthController {
  _FakeAuthController(this._role);
  final UserRole _role;

  @override
  AuthState build() => AuthState.authenticated(
        AuthUser(
          email: 'admin@hamrospace.dev',
          fullName: 'Admin User',
          emailVerified: true,
          role: _role,
        ),
      );
}

class _FakeMyListingsNotifier extends MyListingsNotifier {
  _FakeMyListingsNotifier(this._items);
  final List<ListingSummary> _items;

  @override
  PagedState<ListingSummary> build() => PagedState<ListingSummary>(
        items: _items,
      );

  @override
  Future<Result<PageResult<ListingSummary>>> fetchPage(int page) async =>
      Success(PageResult(
        items: _items,
        page: 0,
        size: _items.length,
        totalElements: _items.length,
        totalPages: 1,
        hasNext: false,
        hasPrevious: false,
      ));
}

void main() {
  test('AdminUser and AdminListing parse blockedReason and rejectionReason', () {
    final user = AdminUser.fromJson({
      'id': 'u1',
      'email': 'u@test.com',
      'fullName': 'Test User',
      'role': 'USER',
      'status': 'BLOCKED',
      'emailVerified': true,
      'blockedReason': 'Spam activity',
    });
    expect(user.blockedReason, 'Spam activity');
    expect(user.status, 'BLOCKED');

    final listing = AdminListing.fromJson({
      'id': 'l1',
      'title': '1BHK Flat',
      'address': 'Kathmandu',
      'rent': 15000,
      'status': 'REJECTED',
      'verified': false,
      'active': false,
      'rejectionReason': 'Incomplete address',
      'area': 'Patan',
      'propertyType': 'FLAT',
      'roomType': 'ENTIRE_PLACE',
      'pricingType': 'PER_MONTH',
    });
    expect(listing.rejectionReason, 'Incomplete address');
    expect(listing.status, 'REJECTED');
    expect(listing.area, 'Patan');
    expect(listing.propertyType, PropertyType.flat);
    expect(listing.roomType, RoomType.entirePlace);
    expect(listing.pricingType, PricingType.perMonth);
  });

  testWidgets('ProfileScreen shows Admin Panel for admin role',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => _FakeAuthController(UserRole.admin)),
          myProfileProvider.overrideWith((ref) async => const UserProfile(
                userId: 'u-admin',
                email: 'admin@hamrospace.dev',
                role: UserRole.admin,
                fullName: 'Admin User',
              )),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Admin Panel'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Report an app issue'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Report an app issue'), findsOneWidget);
  });

  testWidgets('ProfileScreen hides Admin Panel for non-admin role',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => _FakeAuthController(UserRole.user)),
          myProfileProvider.overrideWith((ref) async => const UserProfile(
                userId: 'u-user',
                email: 'user@hamrospace.dev',
                role: UserRole.user,
                fullName: 'Regular User',
              )),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Admin Panel'), findsNothing);
  });

  testWidgets('AdminScreen blocks non-admin', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => _FakeAuthController(UserRole.user)),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Admin access required'), findsOneWidget);
  });

  testWidgets('AdminScreen renders all 7 tabs for admin', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => _FakeAuthController(UserRole.admin)),
          adminUsersProvider.overrideWith((ref) async => const []),
          adminListingsProvider.overrideWith((ref) async => const []),
          adminReviewsProvider.overrideWith((ref) async => const []),
          adminRefundRequestsProvider.overrideWith((ref) async => const []),
          adminAmenitiesProvider.overrideWith((ref) async => const []),
          adminBroadcastsProvider.overrideWith((ref) async => const []),
          adminReportedListingsProvider.overrideWith((ref) async => const []),
          adminHomeServicesProvider.overrideWith((ref) async => const []),
          adminServiceCategoriesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in const [
      'Dashboard',
      'Users',
      'Listings',
      'Reviews',
      'Refunds',
      'Amenities',
      'Broadcast',
    ]) {
      expect(
        find.descendant(of: find.byType(TabBar), matching: find.text(label)),
        findsOneWidget,
      );
    }
  });

  testWidgets('AdminScreen Listings tab shows My-listings-style cards and search',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final listings = [
      const AdminListing(
        id: 'l1',
        title: 'Sunny 1BHK Flat',
        address: 'Traffic Chowk, Biratnagar',
        area: 'Traffic Chowk',
        rent: 12000,
        status: 'ACTIVE',
        verified: true,
        active: true,
        propertyType: PropertyType.flat,
        roomType: RoomType.entirePlace,
        pricingType: PricingType.perMonth,
      ),
      const AdminListing(
        id: 'l2',
        title: 'Cozy Private Room',
        address: 'Jhamsikhel, Lalitpur',
        area: 'Jhamsikhel',
        rent: 7500,
        status: 'PENDING',
        verified: false,
        active: true,
        propertyType: PropertyType.room,
        roomType: RoomType.privateRoom,
        pricingType: PricingType.perMonth,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => _FakeAuthController(UserRole.admin)),
          adminUsersProvider.overrideWith((ref) async => const []),
          adminListingsProvider.overrideWith((ref) async => listings),
          adminReviewsProvider.overrideWith((ref) async => const []),
          adminRefundRequestsProvider.overrideWith((ref) async => const []),
          adminAmenitiesProvider.overrideWith((ref) async => const []),
          adminBroadcastsProvider.overrideWith((ref) async => const []),
          adminReportedListingsProvider.overrideWith((ref) async => const []),
          adminHomeServicesProvider.overrideWith((ref) async => const []),
          adminServiceCategoriesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(of: find.byType(TabBar), matching: find.text('Listings')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sunny 1BHK Flat'), findsOneWidget);
    expect(find.text('Flat · Entire place'), findsOneWidget);
    expect(find.text('Cozy Private Room'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Jhamsikhel');
    await tester.pumpAndSettle();

    expect(find.text('Sunny 1BHK Flat'), findsNothing);
    expect(find.text('Cozy Private Room'), findsOneWidget);
  });

  testWidgets('HostScreen (My listings) filters listings with search bar',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final items = [
      const ListingSummary(
        id: 'l1',
        title: 'Garden Studio',
        rent: 14000,
        pricingType: PricingType.perMonth,
        propertyType: PropertyType.flat,
        roomType: RoomType.entirePlace,
        address: 'Sanepa, Lalitpur',
        area: 'Sanepa',
      ),
      const ListingSummary(
        id: 'l2',
        title: 'Student Room',
        rent: 6000,
        pricingType: PricingType.perMonth,
        propertyType: PropertyType.room,
        roomType: RoomType.privateRoom,
        address: 'Baneshwor, Kathmandu',
        area: 'Baneshwor',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => _FakeAuthController(UserRole.user)),
          myListingsProvider.overrideWith(() => _FakeMyListingsNotifier(items)),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const HostScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Garden Studio'), findsOneWidget);
    expect(find.text('Student Room'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Baneshwor');
    await tester.pumpAndSettle();

    expect(find.text('Garden Studio'), findsNothing);
    expect(find.text('Student Room'), findsOneWidget);
  });

  testWidgets('AdminScreen Broadcast tab supports ready-made templates and repeat plans',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => _FakeAuthController(UserRole.admin)),
          adminUsersProvider.overrideWith((ref) async => const []),
          adminListingsProvider.overrideWith((ref) async => const []),
          adminReviewsProvider.overrideWith((ref) async => const []),
          adminRefundRequestsProvider.overrideWith((ref) async => const []),
          adminAmenitiesProvider.overrideWith((ref) async => const []),
          adminBroadcastsProvider.overrideWith((ref) async => const []),
          adminReportedListingsProvider.overrideWith((ref) async => const []),
          adminHomeServicesProvider.overrideWith((ref) async => const []),
          adminServiceCategoriesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final broadcastTab =
        find.descendant(of: find.byType(TabBar), matching: find.text('Broadcast'));
    await tester.ensureVisible(broadcastTab);
    await tester.pumpAndSettle();
    await tester.tap(broadcastTab);
    await tester.pumpAndSettle();

    expect(find.text('Ready-made templates'), findsOneWidget);
    expect(find.text('New verified rooms'), findsOneWidget);

    await tester.tap(find.text('New verified rooms'));
    await tester.pumpAndSettle();

    expect(find.text('New verified rooms & flats added'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Schedule repeat plan'), findsOneWidget);
  });

  testWidgets('AdminScreen Broadcast Scheduled & Ongoing shows broadcasts and stop button',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final broadcasts = [
      AdminBroadcast(
        broadcastId: 'bc-1',
        type: 'ANNOUNCEMENT',
        title: 'Weekly Rooms Digest',
        message: 'Check out new rooms this week.',
        status: 'SCHEDULED',
        recurrence: 'WEEKLY',
        recipientCount: 42,
        scheduledAt: DateTime(2026, 12, 20, 9, 0),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => _FakeAuthController(UserRole.admin)),
          adminUsersProvider.overrideWith((ref) async => const []),
          adminListingsProvider.overrideWith((ref) async => const []),
          adminReviewsProvider.overrideWith((ref) async => const []),
          adminRefundRequestsProvider.overrideWith((ref) async => const []),
          adminAmenitiesProvider.overrideWith((ref) async => const []),
          adminBroadcastsProvider.overrideWith((ref) async => broadcasts),
          adminHomeServicesProvider.overrideWith((ref) async => const []),
          adminServiceCategoriesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final broadcastTab =
        find.descendant(of: find.byType(TabBar), matching: find.text('Broadcast'));
    await tester.ensureVisible(broadcastTab);
    await tester.pumpAndSettle();
    await tester.tap(broadcastTab);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scheduled (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Weekly Rooms Digest'), findsOneWidget);
    expect(find.text('WEEKLY'), findsOneWidget);
    expect(find.text('42 recipients'), findsOneWidget);
    expect(find.text('Cancel scheduled'), findsOneWidget);
  });

  testWidgets('AdminScreen Reports tab shows most reported listings and reports',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    const summaries = [
      AdminReportedListingSummary(
        listingId: 'l-low',
        listingTitle: 'Quiet Room',
        listingAddress: 'Patan',
        listingStatus: 'ACTIVE',
        verified: true,
        active: true,
        reportCount: 2,
        openReportCount: 1,
      ),
      AdminReportedListingSummary(
        listingId: 'l-high',
        listingTitle: 'Mismatch Flat',
        listingAddress: 'Thamel',
        listingStatus: 'ACTIVE',
        verified: false,
        active: true,
        reportCount: 21,
        openReportCount: 15,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authControllerProvider.overrideWith(() => _FakeAuthController(UserRole.admin)),
          adminUsersProvider.overrideWith((ref) async => const []),
          adminListingsProvider.overrideWith((ref) async => const []),
          adminReviewsProvider.overrideWith((ref) async => const []),
          adminRefundRequestsProvider.overrideWith((ref) async => const []),
          adminAmenitiesProvider.overrideWith((ref) async => const []),
          adminBroadcastsProvider.overrideWith((ref) async => const []),
          adminReportedListingsProvider.overrideWith((ref) async => summaries),
          adminListingReportsProvider(null).overrideWith((ref) async => const []),
          adminAppReportSummariesProvider.overrideWith((ref) async => const [
                AdminAppReportTopicSummary(
                  topic: 'MAP_OR_LOCATION_ISSUE',
                  reportCount: 9,
                  openReportCount: 4,
                ),
              ]),
          adminAppReportsProvider(null).overrideWith((ref) async => const []),
          adminHomeServicesProvider.overrideWith((ref) async => const []),
          adminServiceCategoriesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AdminScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final reportsTab =
        find.descendant(of: find.byType(TabBar), matching: find.text('Reports'));
    await tester.ensureVisible(reportsTab);
    await tester.pumpAndSettle();
    await tester.tap(reportsTab);
    await tester.pumpAndSettle();

    expect(find.text('Mismatch Flat'), findsOneWidget);
    expect(find.text('21 reports'), findsOneWidget);
    expect(find.text('15 OPEN'), findsOneWidget);

    await tester.tap(find.text('App issues'));
    await tester.pumpAndSettle();

    expect(find.text('Most repeated app issues'), findsOneWidget);
    expect(find.text('Map or location not working'), findsOneWidget);
    expect(find.text('9 reports'), findsOneWidget);
  });
}
