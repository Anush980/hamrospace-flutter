import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hamrospace/core/di/core_providers.dart';

/// Persistent per-user storage for the Add listing wizard draft.
///
/// Draft metadata is stored as JSON under a per-user SharedPreferences key.
/// New photos are copied into a per-user directory so they survive app restart
/// and are deleted when the draft is discarded or published.
class ListingDraftStore {
  const ListingDraftStore({Future<Directory> Function()? directoryProvider})
      : _directoryProvider = directoryProvider;

  static const legacyKey = 'add_listing_draft_v2';
  static const _prefix = 'add_listing_draft_v3_';

  final Future<Directory> Function()? _directoryProvider;

  String _keyFor(String userKey) => '$_prefix${userKey.toLowerCase()}';

  String _safeFolderName(String userKey) {
    final safe = userKey.toLowerCase().replaceAll(RegExp(r'[^a-z0-9._-]'), '_');
    return safe.isEmpty ? 'user' : safe;
  }

  Future<Directory> _userDir(String userKey) async {
    final root = _directoryProvider == null
        ? await getApplicationDocumentsDirectory()
        : await _directoryProvider();
    final dir = Directory('${root.path}/listing_drafts/${_safeFolderName(userKey)}');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Drop the pre-v3 unowned draft so it is never offered to whoever logs in.
  Future<void> discardLegacyUnownedDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(legacyKey)) {
        await prefs.remove(legacyKey);
      }
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> load(String userKey) async {
    await discardLegacyUnownedDraft();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyFor(userKey));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String userKey, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyFor(userKey), jsonEncode(data));
    } catch (_) {
      // Autosave is best-effort and must never block the wizard.
    }
  }

  Future<String?> copyPhoto(String userKey, String sourcePath) async {
    try {
      final source = File(sourcePath);
      if (!await source.exists()) return null;
      final dir = await _userDir(userKey);
      final ext = sourcePath.contains('.') ? sourcePath.split('.').last : 'jpg';
      final name = 'photo_${DateTime.now().microsecondsSinceEpoch}.$ext';
      final copied = await source.copy('${dir.path}/$name');
      return copied.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteCopiedPhotos(String userKey, Iterable<String> paths) async {
    try {
      final root = _directoryProvider == null
          ? await getApplicationDocumentsDirectory()
          : await _directoryProvider();
      final userDir = Directory('${root.path}/listing_drafts/${_safeFolderName(userKey)}');
      final canonicalUser = userDir.path;
      for (final path in paths) {
        if (path.isEmpty) continue;
        final normalized = File(path).absolute.path;
        // Only delete files that live in this user's draft folder.
        if (!normalized.startsWith(canonicalUser)) continue;
        final file = File(normalized);
        if (await file.exists()) await file.delete();
      }
    } catch (_) {}
  }

  Future<void> discard(String userKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyFor(userKey));
      final paths = <String>[];
      if (raw != null && raw.isNotEmpty) {
        try {
          final map = jsonDecode(raw);
          if (map is Map && map['photos'] is List) {
            paths.addAll((map['photos'] as List).map((e) => '$e'));
          }
        } catch (_) {}
      }
      await prefs.remove(_keyFor(userKey));
      await deleteCopiedPhotos(userKey, paths);
    } catch (_) {}
  }
}

final listingDraftStoreProvider = Provider<ListingDraftStore>(
  (ref) => const ListingDraftStore(),
);
