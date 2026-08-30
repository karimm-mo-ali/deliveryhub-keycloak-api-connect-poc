import '../../domain/entities/auth_tokens.dart';

class TokenModel extends AuthTokens {
  const TokenModel({
    required super.accessToken,
    super.refreshToken,
    super.idToken,
    super.accessTokenExpiry,
  });

  factory TokenModel.fromAppAuthResponse({
    required String accessToken,
    String? refreshToken,
    String? idToken,
    DateTime? accessTokenExpirationDateTime,
  }) {
    return TokenModel(
      accessToken: accessToken,
      refreshToken: refreshToken,
      idToken: idToken,
      accessTokenExpiry: accessTokenExpirationDateTime,
    );
  }
}
