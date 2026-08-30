import 'package:equatable/equatable.dart';

/// Domain-level representation of a token set. Deliberately does not know
/// anything about *how* it was stored (secure storage) or fetched
/// (flutter_appauth) — those are data-layer concerns.
class AuthTokens extends Equatable {
  final String accessToken;
  final String? refreshToken;
  final String? idToken;
  final DateTime? accessTokenExpiry;

  const AuthTokens({
    required this.accessToken,
    this.refreshToken,
    this.idToken,
    this.accessTokenExpiry,
  });

  @override
  List<Object?> get props => [accessToken, refreshToken, idToken, accessTokenExpiry];
}
