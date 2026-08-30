import 'package:equatable/equatable.dart';

/// The authenticated user, as understood by the app.
///
/// [roles] can come from two places depending on what the Backend/API
/// Connect team confirms (see docs/BACKEND_INTEGRATION_CHECKLIST.md):
///   1. Decoded client-side from the access/ID token's `realm_access.roles`
///      or `resource_access.<client>.roles` claim (fast, but never trusted
///      for authorization decisions — the backend must always re-check).
///   2. Returned by the `/profile` API endpoint itself.
///
/// This app treats roles as **display/UX hints only** (e.g. show/hide a
/// button) — never as the source of truth for what the user is allowed to
/// do. The backend/gateway remains the authority; a 403 from the API is
/// always respected even if the local role list suggested otherwise.
class User extends Equatable {
  final String id;
  final String username;
  final String? email;
  final String? fullName;
  final List<String> roles;
  final List<String> scopes;

  const User({
    required this.id,
    required this.username,
    this.email,
    this.fullName,
    this.roles = const [],
    this.scopes = const [],
  });

  bool hasRole(String role) => roles.contains(role);

  @override
  List<Object?> get props => [id, username, email, fullName, roles, scopes];
}
