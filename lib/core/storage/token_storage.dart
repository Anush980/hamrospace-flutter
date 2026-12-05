import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Access + refresh tokens in the platform keystore, cached in memory.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  final FlutterSecureStorage _storage;
  String? _access;
  String? _refresh;
  bool _loaded = false;

  Future<void> _load() async {
    if (_loaded) return;
    try {
      _access = await _storage.read(key: _accessKey);
      _refresh = await _storage.read(key: _refreshKey);
    } catch (_) {
      // Keystore unavailable: keep whatever is already in memory (null on cold start).
    }
    _loaded = true;
  }

  Future<String?> get accessToken async {
    await _load();
    return _access;
  }

  Future<String?> get refreshToken async {
    await _load();
    return _refresh;
  }

  Future<bool> get hasTokens async => (await refreshToken)?.isNotEmpty ?? false;

  Future<void> save({required String accessToken, required String refreshToken}) async {
    // Update memory first: even if the platform keystore write fails, the
    // session must work for this run. Persistence is best-effort.
    _access = accessToken;
    _refresh = refreshToken;
    _loaded = true;
    try {
      await _storage.write(key: _accessKey, value: accessToken);
      await _storage.write(key: _refreshKey, value: refreshToken);
    } catch (_) {
      // Ignore: in-memory tokens keep the user logged in for this session.
    }
  }

  Future<void> clear() async {
    _access = null;
    _refresh = null;
    _loaded = true;
    try {
      await _storage.delete(key: _accessKey);
      await _storage.delete(key: _refreshKey);
    } catch (_) {
      // Ignore: local in-memory session is already cleared.
    }
  }
}
