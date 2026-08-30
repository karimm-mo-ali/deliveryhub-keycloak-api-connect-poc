import '../../../../core/utils/result.dart';
import '../entities/auth_tokens.dart';

/// Contract the domain/presentation layers depend on. The concrete
/// implementation (in data/repositories) is the only place that knows
/// about Keycloak, flutter_appauth, or secure storage.
abstract class AuthRepository {
  /// Runs the full Authorization Code + PKCE flow via the system
  /// browser/custom tab, then persists the resulting tokens.
  Future<Result<AuthTokens>> login();

  /// Attempts to restore a session from previously persisted tokens on
  /// app start. Returns `Right(null)` (not a failure) if there's simply
  /// no stored session yet.
  Future<Result<AuthTokens?>> restoreSession();

  /// Exchanges the stored refresh token for a new token pair.
  /// Used both proactively and reactively (by the Dio interceptor on 401).
  Future<Result<AuthTokens>> refreshTokens();

  /// Revokes/clears the local session. Best-effort calls Keycloak's
  /// end-session endpoint; always clears local storage regardless.
  Future<Result<void>> logout();

  /// True if a (possibly expired) session exists locally.
  Future<bool> hasStoredSession();
}
