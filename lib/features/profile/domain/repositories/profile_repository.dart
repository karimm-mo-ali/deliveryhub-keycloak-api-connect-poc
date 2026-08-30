import '../../../../core/utils/result.dart';
import '../../../auth/domain/entities/user.dart';

/// Fetches the authenticated user's profile through the API Connect
/// gateway. Depends on [User] from the auth feature deliberately — "the
/// authenticated user" is one concept, and duplicating that entity per
/// feature would just invite drift.
abstract class ProfileRepository {
  Future<Result<User>> getCurrentUserProfile();
}
