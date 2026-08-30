import '../../../../core/utils/result.dart';
import '../entities/auth_tokens.dart';
import '../repositories/auth_repository.dart';

/// Exchanges the stored refresh token for a new access/refresh pair.
///
/// Called from two places: the Dio auth interceptor (reactively, on a
/// 401), and AuthCubit (proactively, e.g. a "refresh now" debug action).
/// Both funnel through the same single-flight lock in [AuthInterceptor] /
/// [TokenRefreshCoordinator] so concurrent calls never race.
class RefreshTokenUseCase {
  final AuthRepository _repository;
  const RefreshTokenUseCase(this._repository);

  Future<Result<AuthTokens>> call() => _repository.refreshTokens();
}
