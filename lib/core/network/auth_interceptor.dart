import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage_service.dart';
import 'token_refresh_coordinator.dart';

/// Called when a refresh attempt fails outright (refresh token invalid,
/// expired, or revoked) — the app has no way to silently recover and must
/// send the user back to the login screen.
typedef OnSessionExpired = void Function();

/// Function signature the interceptor uses to actually perform a refresh.
/// Kept abstract (rather than depending on AuthRepository directly) so
/// this stays a pure networking concern with no import cycle back into
/// the auth feature.
typedef RefreshTokensFn = Future<bool> Function();

/// Attaches `Authorization: Bearer <token>` to every request, and
/// implements the full 401/403 contract:
///
/// - 401: attempt exactly one token refresh (shared across concurrent
///   401s via [TokenRefreshCoordinator]), save the new token, retry the
///   original request once. If refresh fails, clear session and notify
///   [onSessionExpired].
/// - 403: never triggers a refresh — surfaced as-is (an authorization
///   error, not an authentication one).
class AuthInterceptor extends Interceptor {
  final TokenStorageService _tokenStorage;
  final TokenRefreshCoordinator _refreshCoordinator;
  final RefreshTokensFn _refreshTokens;
  final OnSessionExpired _onSessionExpired;
  final Dio _dio;

  static const _kRetriedFlag = 'delivery_hub.retried_after_refresh';

  AuthInterceptor({
    required TokenStorageService tokenStorage,
    required TokenRefreshCoordinator refreshCoordinator,
    required RefreshTokensFn refreshTokens,
    required OnSessionExpired onSessionExpired,
    required Dio dio,
  })  : _tokenStorage = tokenStorage,
        _refreshCoordinator = refreshCoordinator,
        _refreshTokens = refreshTokens,
        _onSessionExpired = onSessionExpired,
        _dio = dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final stored = await _tokenStorage.readTokens();
    if (stored != null) {
      options.headers['Authorization'] = 'Bearer ${stored.accessToken}';
    }

    // TODO(API_CONNECT): If the gateway requires an additional
    // subscription key alongside the bearer token, attach it here.
    if (AppConfig.apiConnectClientIdHeader != null &&
        AppConfig.apiConnectClientId != null) {
      options.headers[AppConfig.apiConnectClientIdHeader!] =
          AppConfig.apiConnectClientId;
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final requestOptions = err.requestOptions;

    // 403: authenticated but not authorized. Never attempt a refresh —
    // a new access token won't grant a role/scope the user doesn't have.
    if (statusCode == 403) {
      return handler.next(err);
    }

    final alreadyRetried = requestOptions.extra[_kRetriedFlag] == true;
    if (statusCode != 401 || alreadyRetried) {
      return handler.next(err);
    }

    // Single-flight refresh: if 5 requests 401 at once, only one actually
    // calls the token endpoint — the rest await the same result.
    final refreshed = await _refreshCoordinator.refresh(_refreshTokens);

    if (!refreshed) {
      _onSessionExpired();
      return handler.next(err);
    }

    try {
      final stored = await _tokenStorage.readTokens();
      final retryOptions = requestOptions.copyWith(
        extra: {...requestOptions.extra, _kRetriedFlag: true},
        headers: {
          ...requestOptions.headers,
          if (stored != null) 'Authorization': 'Bearer ${stored.accessToken}',
        },
      );

      final response = await _dio.fetch(retryOptions);
      return handler.resolve(response);
    } on DioException catch (retryError) {
      return handler.next(retryError);
    }
  }
}
