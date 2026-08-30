import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state — app just launched, we haven't checked for a stored
/// session yet.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Restoring session from secure storage / refreshing an expired one.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// The interactive Keycloak login flow is in progress (system browser is
/// open). Kept distinct from [AuthLoading] so the UI can show a different
/// message ("waiting for you to sign in" vs. a generic spinner).
class AuthLoggingIn extends AuthState {
  const AuthLoggingIn();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated();
}

class AuthUnauthenticated extends AuthState {
  final Failure? reason;
  const AuthUnauthenticated({this.reason});

  @override
  List<Object?> get props => [reason];
}

class AuthFailure extends AuthState {
  final Failure failure;
  const AuthFailure(this.failure);

  @override
  List<Object?> get props => [failure];
}
