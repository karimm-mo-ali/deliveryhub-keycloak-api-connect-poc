import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../error/exceptions.dart';

/// Immutable snapshot of the current token state.
class StoredTokens {
  final String accessToken;
  final String? refreshToken;
  final String? idToken;

  /// Access-token expiry, computed at store time from `expires_in`.
  final DateTime? accessTokenExpiry;

  const StoredTokens({
    required this.accessToken,
    this.refreshToken,
    this.idToken,
    this.accessTokenExpiry,
  });

  bool get isAccessTokenExpired {
    if (accessTokenExpiry == null) return false;
    // 30s clock-skew buffer so we refresh slightly before the server
    // would reject the token.
    return DateTime.now().isAfter(
      accessTokenExpiry!.subtract(const Duration(seconds: 30)),
    );
  }
}

/// Wraps [FlutterSecureStorage] so tokens are the ONLY place in the app
/// that touches the platform keystore/keychain directly.
///
/// Why this exists as its own service (rather than inline in AuthRepository
/// or the Dio interceptor): both the auth feature *and* the networking
/// layer need to read/write tokens, and neither should own the other.
class TokenStorageService {
  final FlutterSecureStorage _storage;

  static const _kAccessToken = 'delivery_hub.access_token';
  static const _kRefreshToken = 'delivery_hub.refresh_token';
  static const _kIdToken = 'delivery_hub.id_token';
  static const _kAccessTokenExpiry = 'delivery_hub.access_token_expiry';

  TokenStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
    String? idToken,
    DateTime? accessTokenExpiry,
  }) async {
    try {
      await Future.wait([
        _storage.write(key: _kAccessToken, value: accessToken),
        if (refreshToken != null)
          _storage.write(key: _kRefreshToken, value: refreshToken),
        if (idToken != null) _storage.write(key: _kIdToken, value: idToken),
        if (accessTokenExpiry != null)
          _storage.write(
            key: _kAccessTokenExpiry,
            value: accessTokenExpiry.toIso8601String(),
          ),
      ]);
    } catch (e) {
      throw TokenStorageException('Failed to persist tokens: $e');
    }
  }

  Future<StoredTokens?> readTokens() async {
    try {
      final access = await _storage.read(key: _kAccessToken);
      if (access == null) return null;

      final refresh = await _storage.read(key: _kRefreshToken);
      final id = await _storage.read(key: _kIdToken);
      final expiryRaw = await _storage.read(key: _kAccessTokenExpiry);

      return StoredTokens(
        accessToken: access,
        refreshToken: refresh,
        idToken: id,
        accessTokenExpiry: expiryRaw != null ? DateTime.tryParse(expiryRaw) : null,
      );
    } catch (e) {
      throw TokenStorageException('Failed to read tokens: $e');
    }
  }

  Future<String?> readRefreshToken() async {
    try {
      return await _storage.read(key: _kRefreshToken);
    } catch (e) {
      throw TokenStorageException('Failed to read refresh token: $e');
    }
  }

  Future<void> clear() async {
    try {
      await Future.wait([
        _storage.delete(key: _kAccessToken),
        _storage.delete(key: _kRefreshToken),
        _storage.delete(key: _kIdToken),
        _storage.delete(key: _kAccessTokenExpiry),
      ]);
    } catch (e) {
      throw TokenStorageException('Failed to clear tokens: $e');
    }
  }
}
