import '../../../auth/domain/entities/user.dart';

/// TODO(BACKEND): Confirm the exact `/profile` response contract. Fields
/// below are a reasonable guess based on typical Keycloak-fronted APIs —
/// adjust the key names once the real contract is provided.
///
/// Expected shape (guess):
/// ```json
/// {
///   "sub": "a1b2c3",
///   "preferred_username": "karim",
///   "email": "karim@example.com",
///   "name": "Karim A.",
///   "roles": ["driver", "customer"],
///   "scopes": ["orders:read", "orders:write"]
/// }
/// ```
class UserModel extends User {
  const UserModel({
    required super.id,
    required super.username,
    super.email,
    super.fullName,
    super.roles,
    super.scopes,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['sub'] ?? json['id'] ?? '').toString(),
      username: (json['preferred_username'] ?? json['username'] ?? '').toString(),
      email: json['email'] as String?,
      fullName: (json['name'] ?? json['full_name']) as String?,
      roles: _stringList(json['roles']),
      scopes: _stringList(json['scopes']),
    );
  }

  static List<String> _stringList(dynamic value) {
    if (value is List) return value.map((e) => e.toString()).toList();
    return const [];
  }
}
