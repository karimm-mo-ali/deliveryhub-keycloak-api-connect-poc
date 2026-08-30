import 'package:equatable/equatable.dart';

/// Domain-level failures. The presentation layer only ever sees these —
/// never a [DioException] or raw HTTP status code. This is what keeps
/// networking details out of the UI (see [ErrorMapper]).
abstract class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

/// 400 — the request itself was malformed.
class BadRequestFailure extends Failure {
  const BadRequestFailure([super.message = 'The request was invalid.']);
}

/// 401 after a refresh attempt already failed (or no session at all).
/// The UI should react to this by routing to the login screen.
class UnauthenticatedFailure extends Failure {
  const UnauthenticatedFailure(
      [super.message = 'Your session has expired. Please log in again.']);
}

/// 403 — the user is authenticated but lacks the role/scope required.
/// Never triggers a token refresh (see AuthInterceptor).
class ForbiddenFailure extends Failure {
  const ForbiddenFailure(
      [super.message = 'You do not have permission to do this.']);
}

/// 404 — resource not found.
class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'The requested item was not found.']);
}

/// 409 — conflict (e.g. duplicate order, stale update).
class ConflictFailure extends Failure {
  const ConflictFailure([super.message = 'This conflicts with existing data.']);
}

/// 422 — semantically invalid payload (validation errors from the API).
class ValidationFailure extends Failure {
  final Map<String, List<String>>? fieldErrors;

  const ValidationFailure(
      [super.message = 'Some fields are invalid.', this.fieldErrors]);

  @override
  List<Object?> get props => [message, fieldErrors];
}

/// 429 — rate limited, typically by the API Connect gateway policy.
class RateLimitedFailure extends Failure {
  final Duration? retryAfter;

  const RateLimitedFailure(
      [super.message = 'Too many requests. Please slow down.', this.retryAfter]);

  @override
  List<Object?> get props => [message, retryAfter];
}

/// 500 — unexpected backend error.
class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Something went wrong on our end.']);
}

/// 502/503 — the gateway or an upstream service is unavailable.
class ServiceUnavailableFailure extends Failure {
  const ServiceUnavailableFailure(
      [super.message = 'The service is temporarily unavailable.']);
}

/// Request timed out (connect, send, or receive).
class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = 'The request timed out.']);
}

/// No connectivity / DNS / socket-level failure.
class NetworkFailure extends Failure {
  const NetworkFailure(
      [super.message = 'No internet connection. Please check your network.']);
}

/// Anything that doesn't cleanly map to the above.
class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'An unexpected error occurred.']);
}

/// Local/session-layer failures that never touch the network at all.
class TokenStorageFailure extends Failure {
  const TokenStorageFailure(
      [super.message = 'Could not access secure storage.']);
}

class AuthCancelledFailure extends Failure {
  const AuthCancelledFailure([super.message = 'Login was cancelled.']);
}
