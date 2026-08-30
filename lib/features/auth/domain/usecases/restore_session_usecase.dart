import '../../../../core/utils/result.dart';
import '../entities/auth_tokens.dart';
import '../repositories/auth_repository.dart';

/// Attempts to restore a previously authenticated session on app start.
class RestoreSessionUseCase {
  final AuthRepository _repository;
  const RestoreSessionUseCase(this._repository);

  Future<Result<AuthTokens?>> call() => _repository.restoreSession();
}
