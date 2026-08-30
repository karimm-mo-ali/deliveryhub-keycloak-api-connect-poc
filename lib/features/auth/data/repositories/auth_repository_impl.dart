import 'package:dartz/dartz.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/auth_tokens.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/keycloak_auth_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final KeycloakAuthDataSource _authDataSource;
  final TokenStorageService _tokenStorage;

  AuthRepositoryImpl({
    required KeycloakAuthDataSource authDataSource,
    required TokenStorageService tokenStorage,
  })  : _authDataSource = authDataSource,
        _tokenStorage = tokenStorage;

  @override
  Future<Result<AuthTokens>> login() async {
    try {
      final tokens = await _authDataSource.login();
      await _persist(tokens);
      return Right(tokens);
    } catch (e) {
      return Left(ErrorMapper.fromException(e));
    }
  }

  @override
  Future<Result<AuthTokens?>> restoreSession() async {
    try {
      final stored = await _tokenStorage.readTokens();
      if (stored == null) return const Right(null);

      final tokens = AuthTokens(
        accessToken: stored.accessToken,
        refreshToken: stored.refreshToken,
        idToken: stored.idToken,
        accessTokenExpiry: stored.accessTokenExpiry,
      );

      // If the access token is still valid, restore as-is. If it's
      // expired but we have a refresh token, proactively refresh rather
      // than waiting for the first API call to hit a 401 — this avoids a
      // flash of "logged in with a dead token" on app start.
      if (!stored.isAccessTokenExpired) {
        return Right(tokens);
      }
      if (stored.refreshToken != null) {
        return await refreshTokens();
      }
      // Expired access token, no refresh token — treat as no session.
      await _tokenStorage.clear();
      return const Right(null);
    } catch (e) {
      return Left(ErrorMapper.fromException(e));
    }
  }

  @override
  Future<Result<AuthTokens>> refreshTokens() async {
    try {
      final refreshToken = await _tokenStorage.readRefreshToken();
      if (refreshToken == null) {
        throw UnauthenticatedException('No refresh token available.');
      }

      final tokens = await _authDataSource.refresh(refreshToken);
      await _persist(tokens);
      return Right(tokens);
    } catch (e) {
      // Any refresh failure means the session cannot be recovered —
      // clear whatever local state remains so the app doesn't keep
      // retrying against a dead refresh token.
      await _tokenStorage.clear();
      return Left(ErrorMapper.fromException(e));
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      final stored = await _tokenStorage.readTokens();
      // Best-effort remote session termination — never blocks local
      // logout (see KeycloakAuthDataSourceImpl.endSession).
      await _authDataSource.endSession(idToken: stored?.idToken);
    } finally {
      await _tokenStorage.clear();
    }
    return const Right(null);
  }

  @override
  Future<bool> hasStoredSession() async {
    final stored = await _tokenStorage.readTokens();
    return stored != null;
  }

  Future<void> _persist(AuthTokens tokens) {
    return _tokenStorage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      idToken: tokens.idToken,
      accessTokenExpiry: tokens.accessTokenExpiry,
    );
  }
}
