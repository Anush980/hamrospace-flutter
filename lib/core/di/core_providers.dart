import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/network/api_client.dart';
import 'package:hamrospace/core/network/auth_interceptor.dart';
import 'package:hamrospace/core/network/presigned_uploader.dart';
import 'package:hamrospace/core/network/session_events.dart';
import 'package:hamrospace/core/network/token_refresher.dart';
import 'package:hamrospace/core/services/local_notification_service.dart';
import 'package:hamrospace/core/services/location_service.dart';
import 'package:hamrospace/core/services/notification_permission_service.dart';
import 'package:hamrospace/core/services/place_search_service.dart';
import 'package:hamrospace/core/services/reverse_geocoder.dart';
import 'package:hamrospace/core/storage/token_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in main() after SharedPreferences.getInstance().
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final sessionEventsProvider = Provider<SessionEvents>((ref) {
  final events = SessionEvents();
  ref.onDispose(events.dispose);
  return events;
});

BaseOptions _baseOptions() => BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      headers: const {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
    );

/// Dio without the auth interceptor: used for token refresh and request retries.
final bareDioProvider = Provider<Dio>((ref) => Dio(_baseOptions()));

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(_baseOptions());
  final bare = ref.watch(bareDioProvider);
  final tokens = ref.watch(tokenStorageProvider);

  dio.interceptors.add(AuthInterceptor(
    tokens: tokens,
    refresher: TokenRefresher(bareDio: bare, tokens: tokens),
    retryDio: bare,
    onSessionExpired: () => ref.read(sessionEventsProvider).notifyExpired(),
  ));

  if (kDebugMode) {
    dio.interceptors.add(LogInterceptor(requestBody: false, responseBody: false));
  }
  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));

final locationServiceProvider = Provider<LocationService>((ref) => const LocationService());

final notificationPermissionServiceProvider =
    Provider<NotificationPermissionService>((ref) => const NotificationPermissionService());

final localNotificationServiceProvider = Provider<LocalNotificationService>((ref) {
  return LocalNotificationService();
});


final reverseGeocoderProvider = Provider<ReverseGeocoder>((ref) => ReverseGeocoder());

final presignedUploaderProvider = Provider<PresignedUploader>((ref) => PresignedUploader());
final placeSearchServiceProvider = Provider<PlaceSearchService>((ref) => PlaceSearchService());
