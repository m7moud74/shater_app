import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/domain/auth_tokens.dart';

/// Persists the session in the platform keychain / keystore.
class TokenStore {
  TokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'shater.access_token';
  static const _refreshTokenKey = 'shater.refresh_token';
  static const _accessExpiryKey = 'shater.access_expires_at';
  static const _refreshExpiryKey = 'shater.refresh_expires_at';
  static const _emailKey = 'shater.email';
  static const _firstNameKey = 'shater.first_name';
  static const _lastNameKey = 'shater.last_name';

  final FlutterSecureStorage _storage;

  Future<AuthTokens?> read() async {
    final access = await _storage.read(key: _accessTokenKey);
    final refresh = await _storage.read(key: _refreshTokenKey);

    if (access == null || refresh == null) return null;

    final accessExpiry = DateTime.tryParse(
      await _storage.read(key: _accessExpiryKey) ?? '',
    );
    final refreshExpiry = DateTime.tryParse(
      await _storage.read(key: _refreshExpiryKey) ?? '',
    );

    return AuthTokens(
      accessToken: access,
      refreshToken: refresh,
      accessTokenExpiresAt: accessExpiry ?? DateTime.now(),
      refreshTokenExpiresAt: refreshExpiry ?? DateTime.now(),
      firstName: await _storage.read(key: _firstNameKey),
      lastName: await _storage.read(key: _lastNameKey),
    );
  }

  Future<void> write(AuthTokens tokens, {String? email}) async {
    await _storage.write(key: _accessTokenKey, value: tokens.accessToken);
    await _storage.write(key: _refreshTokenKey, value: tokens.refreshToken);
    await _storage.write(
      key: _accessExpiryKey,
      value: tokens.accessTokenExpiresAt.toIso8601String(),
    );
    await _storage.write(
      key: _refreshExpiryKey,
      value: tokens.refreshTokenExpiresAt.toIso8601String(),
    );
    if (email != null) {
      await _storage.write(key: _emailKey, value: email);
    }
    if (tokens.firstName != null) {
      await _storage.write(key: _firstNameKey, value: tokens.firstName);
    }
    if (tokens.lastName != null) {
      await _storage.write(key: _lastNameKey, value: tokens.lastName);
    }
  }

  Future<String?> readEmail() => _storage.read(key: _emailKey);

  Future<void> clear() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _accessExpiryKey);
    await _storage.delete(key: _refreshExpiryKey);
    await _storage.delete(key: _emailKey);
    await _storage.delete(key: _firstNameKey);
    await _storage.delete(key: _lastNameKey);
  }
}
