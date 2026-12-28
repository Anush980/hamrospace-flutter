import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/error/failure.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/services/reverse_geocoder.dart';
import 'package:hamrospace/core/theme/app_theme.dart';
import 'package:hamrospace/features/home/presentation/providers/home_providers.dart';
import 'package:hamrospace/features/home/presentation/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedLocationService extends LocationService {
  const _FixedLocationService();

  @override
  Future<Result<GeoPoint>> currentLocation() async =>
      const Success(GeoPoint(27.7172, 85.3240));
}

class _DeniedLocationService extends LocationService {
  const _DeniedLocationService();

  @override
  Future<Result<GeoPoint>> currentLocation() async => const Err(
        Failure(
          type: FailureType.forbidden,
          message: 'Location permission was denied',
        ),
      );
}

class _OfflineGeocoder extends ReverseGeocoder {
  @override
  Future<String?> addressFor(double latitude, double longitude) async => null;
}

void main() {
  testWidgets('home renders recommended and nearest feeds without crashing',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          locationServiceProvider
              .overrideWithValue(const _FixedLocationService()),
          reverseGeocoderProvider.overrideWithValue(_OfflineGeocoder()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeScreen(),
        ),
      ),
    );
    // Auth bootstrap holds the splash for a short minimum duration.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Recommended for you'), 300,
        scrollable: scrollable);
    expect(find.text('Recommended for you'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Nearest to you'), 300,
        scrollable: scrollable);
    expect(find.text('Nearest to you'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'home prompts for location instead of duplicating recommendations',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          locationServiceProvider
              .overrideWithValue(const _DeniedLocationService()),
          reverseGeocoderProvider.overrideWithValue(_OfflineGeocoder()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeScreen(),
        ),
      ),
    );

    // Auth bootstrap holds the splash for a short minimum duration.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Recommended for you'), 300,
        scrollable: scrollable);
    expect(find.text('Recommended for you'), findsOneWidget);

    await tester.scrollUntilVisible(
        find.textContaining('Turn on location'), 300,
        scrollable: scrollable);
    expect(find.textContaining('Turn on location'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home tab refresh scrolls back to the top', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        locationServiceProvider
            .overrideWithValue(const _FixedLocationService()),
        reverseGeocoderProvider.overrideWithValue(_OfflineGeocoder()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeScreen(),
        ),
      ),
    );
    // Auth bootstrap holds the splash for a short minimum duration.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    final controller = container.read(homeScrollControllerProvider);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(controller.position.pixels, greaterThan(0));

    // What the Home tab does: scroll up and refresh the feeds.
    controller.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
    container.read(homeLocationProvider.notifier).load();
    container.read(recommendedFeedProvider.notifier).refresh();
    container.read(nearestFeedProvider.notifier).refresh();
    await tester.pumpAndSettle();

    expect(controller.position.pixels, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('promo banner fits a small screen with large text size',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          locationServiceProvider
              .overrideWithValue(const _FixedLocationService()),
          reverseGeocoderProvider.overrideWithValue(_OfflineGeocoder()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(PageView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
