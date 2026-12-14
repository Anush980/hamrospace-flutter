/// Build-time configuration, read from env.json:
///
///   flutter run --dart-define-from-file=env.json
///
/// env.json (not committed) holds API_BASE_URL, USE_MOCK_API and MAP_API_KEY.
/// See env.example.json. Individual values can also be passed with --dart-define=NAME=value.
/// These are baked in at build time: stop and re-run the app after editing env.json
/// (hot reload will not pick up changes).
class AppConfig {
  const AppConfig._();

  /// 10.0.2.2 is the Android emulator's alias for the host machine's localhost.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080/api',
  );

  /// Use local dummy data instead of the backend. Set USE_MOCK_API to false in env.json
  /// to talk to the real API.
  static const bool useMockApi = bool.fromEnvironment(
    'USE_MOCK_API',
    defaultValue: true,
  );

  /// Enable Khalti online payment flow. Set to false to use cash-on-door only.
  static const bool khaltiEnabled = bool.fromEnvironment(
    'KHALTI_ENABLED',
    defaultValue: false,
  );

  /// CARTO basemaps key (free): https://carto.com/basemaps/apikey
  /// Empty = the map uses plain OpenStreetMap tiles instead.
  static const String mapApiKey = String.fromEnvironment('MAP_API_KEY');

  /// Map look: 'auto' follows the app theme, 'light' or 'dark' forces one style.
  static const String mapStyle = String.fromEnvironment('MAP_STYLE', defaultValue: 'auto');

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// Minimum time the splash is shown so it doesn't flash.
  static const Duration splashMinDuration = Duration(milliseconds: 1400);

  static const int defaultPageSize = 10;
}
