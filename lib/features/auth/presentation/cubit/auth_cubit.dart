import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/session_expiry_notifier.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/restore_session_usecase.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final LoginUseCase _loginUseCase;
  final LogoutUseCase _logoutUseCase;
  final RestoreSessionUseCase _restoreSessionUseCase;
  final SessionExpiryNotifier _sessionExpiryNotifier;

  StreamSubscription<void>? _sessionExpirySub;

  AuthCubit({
    required LoginUseCase loginUseCase,
    required LogoutUseCase logoutUseCase,
    required RestoreSessionUseCase restoreSessionUseCase,
    required SessionExpiryNotifier sessionExpiryNotifier,
  })  : _loginUseCase = loginUseCase,
        _logoutUseCase = logoutUseCase,
        _restoreSessionUseCase = restoreSessionUseCase,
        _sessionExpiryNotifier = sessionExpiryNotifier,
        super(const AuthInitial()) {
    // The Dio auth interceptor calls this when a background token refresh
    // fails (e.g. refresh token revoked/expired) — the cubit is the single
    // place that reacts by flipping the whole app back to unauthenticated,
    // regardless of which screen/request triggered it.
    _sessionExpirySub = _sessionExpiryNotifier.stream.listen((_) {
      if (state is! AuthUnauthenticated) {
        emit(const AuthUnauthenticated(
          reason: UnauthenticatedFailure(
              'Your session has expired. Please log in again.'),
        ));
      }
    });
  }

  Future<void> restoreSession() async {
    emit(const AuthLoading());
    final result = await _restoreSessionUseCase();
    result.fold(
      (failure) => emit(AuthUnauthenticated(reason: failure)),
      (tokens) => emit(
        tokens != null ? const AuthAuthenticated() : const AuthUnauthenticated(),
      ),
    );
  }

  Future<void> login() async {
    emit(const AuthLoggingIn());
    final result = await _loginUseCase();
    result.fold(
      (failure) => emit(AuthUnauthenticated(reason: failure)),
      (_) => emit(const AuthAuthenticated()),
    );
  }

  Future<void> logout() async {
    emit(const AuthLoading());
    await _logoutUseCase();
    // Logout always succeeds locally even if the remote end-session call
    // failed (see AuthRepositoryImpl.logout) — always land on
    // unauthenticated with no failure to display.
    emit(const AuthUnauthenticated());
  }

  @override
  Future<void> close() {
    _sessionExpirySub?.cancel();
    return super.close();
  }
}
