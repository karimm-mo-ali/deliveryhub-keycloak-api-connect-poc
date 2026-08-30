import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:delivery_hub/core/error/failures.dart';
import 'package:delivery_hub/core/network/session_expiry_notifier.dart';
import 'package:delivery_hub/features/auth/domain/entities/auth_tokens.dart';
import 'package:delivery_hub/features/auth/domain/usecases/login_usecase.dart';
import 'package:delivery_hub/features/auth/domain/usecases/logout_usecase.dart';
import 'package:delivery_hub/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:delivery_hub/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:delivery_hub/features/auth/presentation/cubit/auth_state.dart';

class MockLoginUseCase extends Mock implements LoginUseCase {}

class MockLogoutUseCase extends Mock implements LogoutUseCase {}

class MockRestoreSessionUseCase extends Mock implements RestoreSessionUseCase {}

void main() {
  late MockLoginUseCase loginUseCase;
  late MockLogoutUseCase logoutUseCase;
  late MockRestoreSessionUseCase restoreSessionUseCase;
  late SessionExpiryNotifier sessionExpiryNotifier;

  const tokens = AuthTokens(accessToken: 'access', refreshToken: 'refresh');

  setUp(() {
    loginUseCase = MockLoginUseCase();
    logoutUseCase = MockLogoutUseCase();
    restoreSessionUseCase = MockRestoreSessionUseCase();
    sessionExpiryNotifier = SessionExpiryNotifier();
  });

  AuthCubit buildCubit() => AuthCubit(
        loginUseCase: loginUseCase,
        logoutUseCase: logoutUseCase,
        restoreSessionUseCase: restoreSessionUseCase,
        sessionExpiryNotifier: sessionExpiryNotifier,
      );

  blocTest<AuthCubit, AuthState>(
    'login: emits [AuthLoggingIn, AuthAuthenticated] on success',
    build: () {
      when(() => loginUseCase()).thenAnswer((_) async => const Right(tokens));
      return buildCubit();
    },
    act: (cubit) => cubit.login(),
    expect: () => [const AuthLoggingIn(), const AuthAuthenticated()],
  );

  blocTest<AuthCubit, AuthState>(
    'login: emits [AuthLoggingIn, AuthUnauthenticated] when cancelled',
    build: () {
      when(() => loginUseCase())
          .thenAnswer((_) async => const Left(AuthCancelledFailure()));
      return buildCubit();
    },
    act: (cubit) => cubit.login(),
    expect: () => [
      const AuthLoggingIn(),
      isA<AuthUnauthenticated>(),
    ],
  );

  blocTest<AuthCubit, AuthState>(
    'restoreSession: emits AuthAuthenticated when a valid session exists',
    build: () {
      when(() => restoreSessionUseCase()).thenAnswer((_) async => const Right(tokens));
      return buildCubit();
    },
    act: (cubit) => cubit.restoreSession(),
    expect: () => [const AuthLoading(), const AuthAuthenticated()],
  );

  blocTest<AuthCubit, AuthState>(
    'restoreSession: emits AuthUnauthenticated when there is no stored session',
    build: () {
      when(() => restoreSessionUseCase()).thenAnswer((_) async => const Right(null));
      return buildCubit();
    },
    act: (cubit) => cubit.restoreSession(),
    expect: () => [const AuthLoading(), const AuthUnauthenticated()],
  );

  blocTest<AuthCubit, AuthState>(
    'logout: always lands on AuthUnauthenticated',
    build: () {
      when(() => logoutUseCase()).thenAnswer((_) async => const Right(null));
      return buildCubit();
    },
    act: (cubit) => cubit.logout(),
    expect: () => [const AuthLoading(), const AuthUnauthenticated()],
  );

  blocTest<AuthCubit, AuthState>(
    'reacts to SessionExpiryNotifier by emitting AuthUnauthenticated '
    '(triggered when a background token refresh fails)',
    build: buildCubit,
    act: (cubit) => sessionExpiryNotifier.notify(),
    expect: () => [isA<AuthUnauthenticated>()],
  );
}
