import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';

/// Persists secrets (Sanctum token, FCM token).
abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> clearToken();

  Future<String?> readPushToken();
  Future<void> writePushToken(String? token);
}

/// flutter_secure_storage implementation (Keychain / Keystore / WebCrypto).
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() async {
    try {
      return await _storage.read(key: StorageKeys.authToken);
    } catch (_) {
      // Corrupted keystore entry (e.g. after reinstall) => treat as logged out.
      return null;
    }
  }

  @override
  Future<void> writeToken(String token) =>
      _storage.write(key: StorageKeys.authToken, value: token);

  @override
  Future<void> clearToken() async {
    try {
      await _storage.delete(key: StorageKeys.authToken);
    } catch (_) {}
  }

  @override
  Future<String?> readPushToken() async {
    try {
      return await _storage.read(key: StorageKeys.pushToken);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writePushToken(String? token) async {
    if (token == null) {
      await _storage.delete(key: StorageKeys.pushToken);
    } else {
      await _storage.write(key: StorageKeys.pushToken, value: token);
    }
  }
}

/// In-memory storage (tests / fallback).
class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this._token]);

  String? _token;
  String? _push;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async => _token = token;

  @override
  Future<void> clearToken() async => _token = null;

  @override
  Future<String?> readPushToken() async => _push;

  @override
  Future<void> writePushToken(String? token) async => _push = token;
}
