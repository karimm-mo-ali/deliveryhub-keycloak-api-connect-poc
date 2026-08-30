import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import '../config/app_config.dart';
import '../storage/token_storage_service.dart';
import 'auth_interceptor.dart';
import 'session_expiry_notifier.dart';
import 'token_refresh_coordinator.dart';

/// Builds the single [Dio] instance the whole app shares.
///
/// Kept as a factory function (not a class the DI container instantiates
/// blindly) because the auth interceptor needs a `refreshTokens` callback
/// that itself depends on this same Dio instance being fully constructed
/// first — see the two-step wiring below.
class DioClientFactory {
  DioClientFactory._();

  static Dio create({
    required TokenStorageService tokenStorage,
    required TokenRefreshCoordinator refreshCoordinator,
    required SessionExpiryNotifier sessionExpiryNotifier,
    required Future<bool> Function() refreshTokens,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiGatewayBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        headers: const {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: tokenStorage,
        refreshCoordinator: refreshCoordinator,
        refreshTokens: refreshTokens,
        onSessionExpired: sessionExpiryNotifier.notify,
        dio: dio,
      ),
    );

    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          responseHeader: false,
          // Never log tokens/bodies in a way that could leak into crash
          // reports — request/response summaries only.
          request: true,
          responseBody: false,
          requestBody: false,
        ),
      );
    }

    return dio;
  }
}
