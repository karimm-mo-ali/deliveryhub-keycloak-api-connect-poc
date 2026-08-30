import '../../../../core/utils/result.dart';
import '../entities/auth_tokens.dart';
import '../repositories/auth_repository.dart';

/// Kicks off the Authorization Code + PKCE flow through Keycloak.
class LoginUseCase {
  final AuthRepository _repository;
  const LoginUseCase(this._repository);

  Future<Result<AuthTokens>> call() => _repository.login();
}
