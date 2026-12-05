import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

import '../constants/storage_keys.dart';

@lazySingleton
class SecureStorageService {
  SecureStorageService(this._storage);

  final FlutterSecureStorage _storage;

  Future<void> saveToken(String token) =>
      _storage.write(key: StorageKeys.accessToken, value: token);

  Future<String?> getToken() => _storage.read(key: StorageKeys.accessToken);

  Future<void> saveUserId(String userId) =>
      _storage.write(key: StorageKeys.userId, value: userId);

  Future<String?> getUserId() => _storage.read(key: StorageKeys.userId);

  Future<void> saveCachedUserJson(Map<String, dynamic> userJson) =>
      _storage.write(
        key: StorageKeys.cachedUser,
        value: jsonEncode(userJson),
      );

  Future<Map<String, dynamic>?> getCachedUserJson() async {
    final raw = await _storage.read(key: StorageKeys.cachedUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<String> _resolveAiSessionKey() async {
    final userId = await getUserId();
    if (userId != null && userId.isNotEmpty) {
      return '${StorageKeys.aiSessionId}_$userId';
    }
    return StorageKeys.aiSessionId;
  }

  Future<void> saveAiSessionId(String sessionId) async {
    final key = await _resolveAiSessionKey();
    await _storage.write(key: key, value: sessionId);
  }

  Future<String?> getAiSessionId() async {
    final key = await _resolveAiSessionKey();
    return _storage.read(key: key);
  }

  Future<void> clearAiSessionId() async {
    final key = await _resolveAiSessionKey();
    await _storage.delete(key: key);
  }

  Future<void> saveAppLang(String lang) =>
      _storage.write(key: StorageKeys.appLang, value: lang);

  Future<String> getAppLang() async {
    final lang = await _storage.read(key: StorageKeys.appLang);
    return (lang == 'en') ? 'en' : 'ar';
  }

  Future<void> clearAuthSession() async {
    await Future.wait([
      _storage.delete(key: StorageKeys.accessToken),
      _storage.delete(key: StorageKeys.userId),
      _storage.delete(key: StorageKeys.cachedUser),
      _storage.delete(key: StorageKeys.aiSessionId),
    ]);
  }
}
