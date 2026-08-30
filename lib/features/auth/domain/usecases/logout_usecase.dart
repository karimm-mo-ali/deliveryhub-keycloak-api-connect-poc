import '../../../../core/utils/result.dart';
import '../repositories/auth_repository.dart';

/// Clears the local session and best-effort ends the Keycloak session.
class LogoutUseCase {
  final AuthRepository _repository;
  const LogoutUseCase(this._repository);

  Future<Result<void>> call() => _repository.logout();
}
