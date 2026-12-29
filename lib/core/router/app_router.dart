import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:hamrospace/features/auth/presentation/screens/login_screen.dart';
import 'package:hamrospace/features/auth/presentation/screens/register_screen.dart';
import 'package:hamrospace/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:hamrospace/features/auth/presentation/screens/splash_screen.dart';
import 'package:hamrospace/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:hamrospace/features/auth/presentation/screens/welcome_screen.dart';
import 'package:hamrospace/features/booking/presentation/screens/booking_detail_screen.dart';
import 'package:hamrospace/features/booking/presentation/screens/booking_success_screen.dart';
import 'package:hamrospace/features/booking/presentation/screens/checkout_screen.dart';
import 'package:hamrospace/features/booking/presentation/screens/host_requests_screen.dart';
import 'package:hamrospace/features/booking/presentation/screens/bookings_screen.dart';
import 'package:hamrospace/core/storage/welcome_flag.dart';
import 'package:hamrospace/features/activity/presentation/screens/activity_screen.dart';
import 'package:hamrospace/features/home_service/domain/entities/home_service.dart';
import 'package:hamrospace/features/home_service/presentation/screens/home_services_screen.dart';
import 'package:hamrospace/features/home_service/presentation/screens/my_home_services_screen.dart';
import 'package:hamrospace/features/home_service/presentation/screens/submit_home_service_screen.dart';
import 'package:hamrospace/features/home_service/presentation/screens/home_service_detail_screen.dart';
import 'package:hamrospace/features/home_service/presentation/screens/admin_home_services_screen.dart';
import 'package:hamrospace/features/admin/presentation/screens/admin_screen.dart';
import 'package:hamrospace/features/admin/presentation/screens/admin_listing_types_screen.dart';
import 'package:hamrospace/features/home/presentation/screens/home_screen.dart';
import 'package:hamrospace/features/home/presentation/screens/home_shell.dart';
import 'package:hamrospace/features/profile/presentation/screens/account_settings_screen.dart';
import 'package:hamrospace/features/profile/presentation/screens/change_password_screen.dart';
import 'package:hamrospace/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:hamrospace/features/profile/presentation/screens/view_profile_screen.dart';
import 'package:hamrospace/features/profile/presentation/screens/help_centre_screen.dart';
import 'package:hamrospace/features/profile/presentation/screens/contact_us_screen.dart';
import 'package:hamrospace/features/profile/presentation/screens/about_screen.dart';
import 'package:hamrospace/features/profile/presentation/screens/legal_text_screen.dart';
import 'package:hamrospace/features/search/presentation/screens/search_screen.dart';
import 'package:hamrospace/features/listing/presentation/screens/add_listing_screen.dart';
import 'package:hamrospace/features/listing/presentation/screens/edit_listing_screen.dart';
import 'package:hamrospace/features/listing/presentation/screens/host_screen.dart';
import 'package:hamrospace/features/listing/presentation/screens/listing_map_screen.dart';
import 'package:hamrospace/features/review/presentation/screens/reviews_screen.dart';
import 'package:hamrospace/features/saved/presentation/screens/saved_screen.dart';
import 'package:hamrospace/features/listing/presentation/screens/listing_detail_screen.dart';
import 'package:hamrospace/features/profile/presentation/screens/profile_screen.dart';
import 'package:hamrospace/features/notification/presentation/screens/notifications_screen.dart';
import 'package:hamrospace/features/inquiry/presentation/screens/inquiries_screen.dart';

class AppRoutes {
  const AppRoutes._();
  static const root = '/';
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const verifyEmail = '/verify-email';

  static const explore = '/home/feed'; // Home tab
  static const search = '/home/search';
  static const saved = '/saved'; // pushed from Home / Profile
  static const homeServices = '/home-services';
  static const homeServiceDetailPattern = '/home-services/:id';
  static String homeServiceDetail(String id) => '/home-services/$id';
  static const submitHomeService = '/home-services/submit';
  static const myHomeServices = '/home-services/mine';
  static const adminHomeServices = '/admin/home-services';
  static const adminListingTypes = '/admin/listing-types';
  static const bookingsTab = '/home/bookings';
  static const host = '/host/listings'; // My listings (opened from Profile)
  static const profile = '/home/profile';

  static const bookings = '/bookings';
  static const inquiries = '/inquiries';
  static const activity = '/activity';
  static const notifications = '/notifications';
  static const viewProfile = '/profile/view';
  static const editProfile = '/profile/edit';
  static const settings = '/settings';
  static const changePassword = '/settings/password';
  static const helpCentre = '/help';
  static const contactUs = '/contact';
  static const about = '/about';
  static const terms = '/terms';
  static const privacy = '/privacy';
  static const admin = '/admin';
  static const listingPattern = '/listing/:id';
  static const listingEditPattern = '/listing/:id/edit';
  static const checkoutPattern = '/listing/:id/book';
  static String listingEdit(String id) => '/listing/$id/edit';
  static String checkout(String id) => '/listing/$id/book';
  static const bookingSuccessPattern = '/booking/success/:id';
  static String bookingSuccess(String id) => '/booking/success/$id';
  static String listing(String id, {bool focusQuestions = false}) =>
      focusQuestions ? '/listing/$id?focus=questions' : '/listing/$id';

  /// Login / sign-up pages. They can be dismissed; the app is browsable as a guest.
  static const authRoutes = {
    welcome,
    login,
    register,
    forgotPassword,
    resetPassword
  };

  static const bookingPattern = '/bookings/:id';
  static String booking(String id, {bool host = false}) =>
      host ? '/bookings/$id?role=host' : '/bookings/$id';
  static const hostRequests = '/host/requests';
  static const reviewsPattern = '/listing/:id/reviews';
  static String reviews(String id) => '/listing/$id/reviews';
  static const newListing = '/host/new';
  static const mapPattern = '/map';
  static String map(
          {required double lat,
          required double lng,
          required String title,
          String? address}) =>
      Uri(path: mapPattern, queryParameters: {
        'lat': '$lat',
        'lng': '$lng',
        'title': title,
        if (address != null) 'address': address,
      }).toString();

  /// Screens that need a logged-in user (guests are sent to login, then returned).
  static bool isProtected(String loc) =>
      loc == bookings ||
      loc.startsWith('$bookings/') ||
      loc.startsWith('/host/') ||
      loc.startsWith('/booking/') ||
      (loc.startsWith('/listing/') && loc.endsWith('/book')) ||
      loc == saved ||
      loc == admin ||
      loc.startsWith('/admin/') ||
      loc.startsWith('/profile/') ||
      loc.startsWith(settings) ||
      loc == submitHomeService;

  static String _withFrom(String path, String? from) =>
      (from == null || from.isEmpty)
          ? path
          : Uri(path: path, queryParameters: {'from': from}).toString();

  static String loginWith(String? from) => _withFrom(login, from);
  static String registerWith(String? from) => _withFrom(register, from);
  static String verifyEmailWith(String? from) => _withFrom(verifyEmail, from);
}

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run `redirect` whenever the auth state changes.
  final refresh = ValueNotifier<int>(0);
  ref.listen<AuthState>(authControllerProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    errorBuilder: (context, state) => const _NotFoundScreen(),
    redirect: (context, state) {
      final status = ref.read(authControllerProvider).status;
      final loc = state.matchedLocation;

      if (status == AuthStatus.unknown) {
        return loc == AppRoutes.splash ? null : AppRoutes.splash;
      }
      final authed = status == AuthStatus.authenticated;

      if (loc == AppRoutes.root) return AppRoutes.splash;

      if (loc == AppRoutes.splash) {
        if (authed) return AppRoutes.explore;
        final seen = WelcomeFlag.isSeen(ref.read(sharedPreferencesProvider));
        return seen ? AppRoutes.explore : AppRoutes.welcome;
      }
      if (authed && AppRoutes.authRoutes.contains(loc)) {
        // A logged-in user should never see welcome/login/register/forgot/reset.
        // If they were sent here from a protected screen (?from=...), finish that
        // trip; otherwise go to Home.
        final from = state.uri.queryParameters['from'];
        final validFrom = from != null &&
            from.isNotEmpty &&
            !AppRoutes.authRoutes.contains(from) &&
            from != loc;
        return validFrom ? from : AppRoutes.explore;
      }
      if (!authed && AppRoutes.isProtected(loc)) {
        return AppRoutes.loginWith(state.uri.toString());
      }
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.root, redirect: (_, __) => AppRoutes.splash),
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(
          path: AppRoutes.welcome, builder: (_, __) => const WelcomeScreen()),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, state) =>
            LoginScreen(from: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, state) =>
            RegisterScreen(from: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.listingPattern,
        builder: (_, state) => ListingDetailScreen(
          id: state.pathParameters['id']!,
          focusQuestions: state.uri.queryParameters['focus'] == 'questions',
        ),
      ),
      GoRoute(
        path: AppRoutes.listingEditPattern,
        builder: (_, state) =>
            EditListingScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (_, state) =>
            ResetPasswordScreen(initialEmail: state.extra as String?),
      ),
      GoRoute(
          path: AppRoutes.bookings, builder: (_, __) => const BookingsScreen()),
      GoRoute(
          path: AppRoutes.inquiries, builder: (_, __) => const InquiriesScreen()),
      GoRoute(
        path: AppRoutes.bookingPattern,
        builder: (_, state) => BookingDetailScreen(
          id: state.pathParameters['id']!,
          asHost: state.uri.queryParameters['role'] == 'host',
        ),
      ),
      GoRoute(
        path: AppRoutes.reviewsPattern,
        builder: (_, state) =>
            ReviewsScreen(listingId: state.pathParameters['id']!),
      ),
      GoRoute(
          path: AppRoutes.newListing,
          builder: (_, __) => const AddListingScreen()),
      GoRoute(
        path: AppRoutes.checkoutPattern,
        builder: (_, state) =>
            CheckoutScreen(listingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.bookingSuccessPattern,
        builder: (_, state) =>
            BookingSuccessScreen(bookingId: state.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.host, builder: (_, __) => const HostScreen()),
      GoRoute(
          path: AppRoutes.hostRequests,
          builder: (_, __) => const HostRequestsScreen()),
      GoRoute(path: AppRoutes.saved, builder: (_, __) => const SavedScreen()),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (_, state) =>
            VerifyEmailScreen(from: state.uri.queryParameters['from']),
      ),
      GoRoute(
          path: AppRoutes.activity, builder: (_, __) => const ActivityScreen()),
      GoRoute(
          path: AppRoutes.notifications,
          builder: (_, __) => const NotificationsScreen()),
      GoRoute(
        path: AppRoutes.homeServices,
        builder: (_, state) => HomeServicesScreen(
          initialCategoryId: state.uri.queryParameters['categoryId'],
          initialCategoryName: state.uri.queryParameters['categoryName'],
        ),
      ),
      GoRoute(
        path: AppRoutes.submitHomeService,
        builder: (_, state) => SubmitHomeServiceScreen(
          existing: state.extra is HomeServiceProvider
              ? state.extra as HomeServiceProvider
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.myHomeServices,
        builder: (_, __) => const MyHomeServicesScreen(),
      ),
      GoRoute(
        path: AppRoutes.homeServiceDetailPattern,
        builder: (_, state) =>
            HomeServiceDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.adminHomeServices,
        builder: (_, __) => const AdminHomeServicesScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminListingTypes,
        builder: (_, __) => const AdminListingTypesScreen(),
      ),
      GoRoute(
          path: AppRoutes.viewProfile,
          builder: (_, __) => const ViewProfileScreen()),
      GoRoute(
          path: AppRoutes.editProfile,
          builder: (_, __) => const EditProfileScreen()),
      GoRoute(
          path: AppRoutes.settings,
          builder: (_, __) => const AccountSettingsScreen()),
      GoRoute(
          path: AppRoutes.changePassword,
          builder: (_, __) => const ChangePasswordScreen()),
      GoRoute(
          path: AppRoutes.helpCentre,
          builder: (_, __) => const HelpCentreScreen()),
      GoRoute(
          path: AppRoutes.contactUs,
          builder: (_, __) => const ContactUsScreen()),
      GoRoute(
          path: AppRoutes.about, builder: (_, __) => const AboutScreen()),
      GoRoute(path: AppRoutes.terms, builder: (_, __) => const TermsScreen()),
      GoRoute(
          path: AppRoutes.privacy,
          builder: (_, __) => const PrivacyPolicyScreen()),
      GoRoute(path: AppRoutes.admin, builder: (_, __) => const AdminScreen()),
      GoRoute(
        path: AppRoutes.mapPattern,
        builder: (_, state) {
          final q = state.uri.queryParameters;
          return ListingMapScreen(
            latitude: double.tryParse(q['lat'] ?? '') ?? 27.7172,
            longitude: double.tryParse(q['lng'] ?? '') ?? 85.3240,
            title: q['title'] ?? 'Location',
            address: q['address'],
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.explore,
                builder: (_, __) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.search,
                builder: (_, __) => const SearchScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.bookingsTab,
                builder: (_, __) => const BookingsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.profile,
                builder: (_, __) => const ProfileScreen()),
          ]),
        ],
      ),
    ],
  );
  // A dead session (refresh token rejected) sends the user straight back to
  // login, even from public screens, instead of leaving a token error behind.
  final expiredSub = ref.watch(sessionEventsProvider).expired.listen((_) {
    final loc = router.routerDelegate.currentConfiguration.uri.toString();
    if (loc.isEmpty ||
        loc == AppRoutes.splash ||
        AppRoutes.authRoutes.contains(loc)) {
      return;
    }
    router.go(AppRoutes.loginWith(loc));
  });

  ref.onDispose(expiredSub.cancel);
  ref.onDispose(router.dispose);
  return router;
});

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = theme.textTheme;
    final canGoBack = context.canPop();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
                      border: Border.all(
                          color: cs.outlineVariant.withValues(alpha: 0.5)),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(Icons.map_outlined,
                            size: 64,
                            color: cs.onSurfaceVariant.withValues(alpha: 0.45)),
                        Positioned(
                          right: 30,
                          bottom: 30,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: cs.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: cs.outlineVariant),
                            ),
                            child: Icon(Icons.question_mark_rounded,
                                size: 18, color: cs.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Page not found',
                    style:
                        t.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "The page you're looking for doesn't exist or may have been moved.",
                    style: t.bodyMedium
                        ?.copyWith(color: cs.onSurfaceVariant, height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: () => context.go(AppRoutes.root),
                      icon: const Icon(Icons.home_rounded, size: 20),
                      label: const Text('Go Home'),
                    ),
                  ),
                  if (canGoBack) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back_rounded, size: 20),
                        label: const Text('Go Back'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
