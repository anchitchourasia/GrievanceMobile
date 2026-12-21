import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/auth_models.dart';
import '../config/app_config.dart';

abstract class SessionStorage {
  Future<void> saveSession({
    required String token,
    required int expiresInMinutes,
    required AuthUser user,
  });

  Future<void> updateUser(AuthUser user);
  Future<String?> readToken();
  Future<int?> readExpiresAt();
  Future<AuthUser?> readUser();
  Future<bool> isTokenExpired();
  Future<void> clearSession();
  Future<String?> readLocale();
  Future<void> saveLocale(String languageCode);
}

class SecureSessionStorage implements SessionStorage {
  SecureSessionStorage({FlutterSecureStorage? storage})
    : _storage =
          storage ?? const FlutterSecureStorage(aOptions: AndroidOptions());

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveSession({
    required String token,
    required int expiresInMinutes,
    required AuthUser user,
  }) async {
    final expiresAt =
        DateTime.now().millisecondsSinceEpoch + (expiresInMinutes * 60000);
    await Future.wait([
      _storage.write(key: AppConfig.tokenStorageKey, value: token),
      _storage.write(
        key: AppConfig.expiresAtStorageKey,
        value: expiresAt.toString(),
      ),
      _storage.write(key: AppConfig.userStorageKey, value: user.toJsonString()),
    ]);
  }

  @override
  Future<void> updateUser(AuthUser user) async {
    await _storage.write(
      key: AppConfig.userStorageKey,
      value: user.toJsonString(),
    );
  }

  @override
  Future<String?> readToken() => _storage.read(key: AppConfig.tokenStorageKey);

  @override
  Future<int?> readExpiresAt() async {
    final raw = await _storage.read(key: AppConfig.expiresAtStorageKey);
    return raw == null ? null : int.tryParse(raw);
  }

  @override
  Future<AuthUser?> readUser() async {
    final raw = await _storage.read(key: AppConfig.userStorageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return AuthUser.fromJsonString(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> isTokenExpired() async {
    final token = await readToken();
    if (token == null || token.isEmpty) return true;
    final expiresAt = await readExpiresAt();
    if (expiresAt == null) return true;
    return DateTime.now().millisecondsSinceEpoch >= expiresAt;
  }

  @override
  Future<void> clearSession() async {
    await Future.wait([
      _storage.delete(key: AppConfig.tokenStorageKey),
      _storage.delete(key: AppConfig.expiresAtStorageKey),
      _storage.delete(key: AppConfig.userStorageKey),
    ]);
  }

  @override
  Future<String?> readLocale() =>
      _storage.read(key: AppConfig.localeStorageKey);

  @override
  Future<void> saveLocale(String languageCode) =>
      _storage.write(key: AppConfig.localeStorageKey, value: languageCode);
}
