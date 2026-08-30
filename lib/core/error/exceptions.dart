/// Exceptions thrown by the data layer (data sources / repositories).
///
/// These are internal — the repository layer catches them and maps them to
/// [Failure]s before anything reaches domain/presentation. Keeping this
/// separate from [Failure] lets the data layer carry richer, HTTP-specific
/// detail (status codes, raw bodies) without leaking it upward.
class ServerException implements Exception {
  final int? statusCode;
  final String message;
  final dynamic data;

  ServerException({this.statusCode, required this.message, this.data});

  @override
  String toString() => 'ServerException($statusCode): $message';
}

class NetworkException implements Exception {
  final String message;
  NetworkException([this.message = 'Network error']);

  @override
  String toString() => 'NetworkException: $message';
}

class TimeoutException implements Exception {
  final String message;
  TimeoutException([this.message = 'Request timed out']);

  @override
  String toString() => 'TimeoutException: $message';
}

class CacheException implements Exception {
  final String message;
  CacheException([this.message = 'Local cache error']);

  @override
  String toString() => 'CacheException: $message';
}

class UnauthenticatedException implements Exception {
  final String message;
  UnauthenticatedException([this.message = 'Not authenticated']);

  @override
  String toString() => 'UnauthenticatedException: $message';
}

class ForbiddenException implements Exception {
  final String message;
  ForbiddenException([this.message = 'Forbidden']);

  @override
  String toString() => 'ForbiddenException: $message';
}

/// Thrown by [TokenStorageService] when secure storage cannot be read or
/// written (e.g. keystore unavailable).
class TokenStorageException implements Exception {
  final String message;
  TokenStorageException([this.message = 'Token storage error']);

  @override
  String toString() => 'TokenStorageException: $message';
}

/// Thrown by [AuthService] when the user cancels the Keycloak login/consent
/// flow, or the OS-level browser flow is dismissed.
class AuthCancelledException implements Exception {
  final String message;
  AuthCancelledException([this.message = 'Authentication was cancelled']);

  @override
  String toString() => 'AuthCancelledException: $message';
}
