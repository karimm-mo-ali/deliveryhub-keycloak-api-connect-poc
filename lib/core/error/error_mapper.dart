import 'package:dio/dio.dart';

import 'exceptions.dart' as app_exceptions;
import 'failures.dart';

/// Single source of truth for turning "anything that went wrong" into a
/// [Failure] the UI can safely render.
///
/// This is deliberately the *only* place in the app that inspects
/// [DioException]/status codes directly. Everywhere else — repositories,
/// cubits, widgets — works with [Failure] only. That's what satisfies the
/// "do not expose DioException to the UI" requirement.
class ErrorMapper {
  const ErrorMapper._();

  static Failure fromDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      // Added in newer `dio` releases — occurs when the response
      // transformer (e.g. JSON decoding) itself times out. Treated the
      // same as any other timeout from the UI's perspective.
      case DioExceptionType.transformTimeout:
        return const TimeoutFailure();

      case DioExceptionType.connectionError:
        return const NetworkFailure();

      case DioExceptionType.cancel:
        return const UnknownFailure('Request was cancelled.');

      case DioExceptionType.badResponse:
        return _fromStatusCode(
          e.response?.statusCode,
          e.response?.data,
        );

      case DioExceptionType.badCertificate:
        return const NetworkFailure('A secure connection could not be established.');

      case DioExceptionType.unknown:
        return const UnknownFailure();
    }
  }

  static Failure _fromStatusCode(int? statusCode, dynamic data) {
    final serverMessage = _extractMessage(data);

    switch (statusCode) {
      case 400:
        return BadRequestFailure(serverMessage ?? 'The request was invalid.');
      case 401:
        return UnauthenticatedFailure(
            serverMessage ?? 'Your session has expired. Please log in again.');
      case 403:
        return ForbiddenFailure(
            serverMessage ?? 'You do not have permission to do this.');
      case 404:
        return NotFoundFailure(serverMessage ?? 'Not found.');
      case 409:
        return ConflictFailure(serverMessage ?? 'This conflicts with existing data.');
      case 422:
        return ValidationFailure(
          serverMessage ?? 'Some fields are invalid.',
          _extractFieldErrors(data),
        );
      case 429:
        return RateLimitedFailure(
          serverMessage ?? 'Too many requests. Please slow down.',
          _extractRetryAfter(data),
        );
      case 500:
        return ServerFailure(serverMessage ?? 'Something went wrong on our end.');
      case 502:
      case 503:
        return ServiceUnavailableFailure(
            serverMessage ?? 'The service is temporarily unavailable.');
      default:
        return UnknownFailure(serverMessage ?? 'An unexpected error occurred.');
    }
  }

  static Failure fromException(Object error) {
    if (error is app_exceptions.NetworkException) return const NetworkFailure();
    if (error is app_exceptions.TimeoutException) return const TimeoutFailure();
    if (error is app_exceptions.UnauthenticatedException) {
      return const UnauthenticatedFailure();
    }
    if (error is app_exceptions.ForbiddenException) {
      return const ForbiddenFailure();
    }
    if (error is app_exceptions.TokenStorageException) {
      return const TokenStorageFailure();
    }
    if (error is app_exceptions.AuthCancelledException) {
      return const AuthCancelledFailure();
    }
    if (error is app_exceptions.ServerException) {
      return _fromStatusCode(error.statusCode, error.data);
    }
    if (error is DioException) return fromDioException(error);
    return const UnknownFailure();
  }

  /// Best-effort extraction of a human-readable message from the API
  /// error body.
  /// TODO(BACKEND): Confirm the standard error envelope shape (e.g.
  /// `{ "message": "...", "errors": {...} }`) so this stays in sync with
  /// what API Connect / the backend actually returns.
  static String? _extractMessage(dynamic data) {
    if (data is Map) {
      final msg = data['message'] ?? data['error_description'] ?? data['error'];
      if (msg is String) return msg;
    }
    return null;
  }

  static Map<String, List<String>>? _extractFieldErrors(dynamic data) {
    if (data is Map && data['errors'] is Map) {
      final raw = data['errors'] as Map;
      return raw.map((key, value) => MapEntry(
            key.toString(),
            (value is List) ? value.map((e) => e.toString()).toList() : [value.toString()],
          ));
    }
    return null;
  }

  static Duration? _extractRetryAfter(dynamic data) {
    if (data is Map && data['retry_after'] != null) {
      final seconds = int.tryParse(data['retry_after'].toString());
      if (seconds != null) return Duration(seconds: seconds);
    }
    return null;
  }
}
