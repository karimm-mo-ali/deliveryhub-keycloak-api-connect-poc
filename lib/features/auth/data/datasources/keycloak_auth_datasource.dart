import 'package:flutter_appauth/flutter_appauth.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/error/exceptions.dart';
import '../models/token_model.dart';

/// The only file in the app that talks to `flutter_appauth` directly.
///
/// Responsible purely for the OIDC mechanics (Authorization Code + PKCE,
/// token exchange, refresh, end-session) — it knows nothing about how
/// tokens get stored or how the rest of the app is structured.
///
/// TODO(KEYCLOAK): Once real values are provided, double-check the
/// discovery document at
/// `${AppConfig.keycloakIssuer}/.well-known/openid-configuration`
/// exposes `authorization_endpoint`, `token_endpoint`, and
/// `end_session_endpoint` as expected — some Keycloak proxy setups rewrite
/// these and flutter_appauth needs them to match the app's redirect config.
abstract class KeycloakAuthDataSource {
  Future<TokenModel> login();
  Future<TokenModel> refresh(String refreshToken);
  Future<void> endSession({String? idToken});
}

class KeycloakAuthDataSourceImpl implements KeycloakAuthDataSource {
  final FlutterAppAuth _appAuth;

  KeycloakAuthDataSourceImpl({FlutterAppAuth? appAuth})
      : _appAuth = appAuth ?? const FlutterAppAuth();

  @override
  Future<TokenModel> login() async {
    try {
      final result = await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          AppConfig.keycloakClientId,
          AppConfig.keycloakRedirectUri,
          issuer: AppConfig.keycloakIssuer,
          scopes: AppConfig.keycloakScopes,
          // Authorization Code + PKCE — flutter_appauth generates and
          // manages the code_verifier/code_challenge automatically for
          // this request type. No client secret is ever supplied here.
          //
          // NOTE: depending on the exact flutter_appauth version resolved,
          // a private/ephemeral browser session can be requested via
          // `preferEphemeralSession: true` (older versions) or
          // `externalUserAgent: ExternalUserAgent.ephemeralAsWebAuthenticationSession`
          // (flutter_appauth_platform_interface >= 8.0.0). Left out here
          // to stay compatible across versions — add whichever matches
          // the resolved dependency if a private session is desired.
        ),
      );

      if (result.accessToken == null) {
        throw AuthCancelledException('No access token returned by Keycloak.');
      }

      return TokenModel.fromAppAuthResponse(
        accessToken: result.accessToken!,
        refreshToken: result.refreshToken,
        idToken: result.idToken,
        accessTokenExpirationDateTime: result.accessTokenExpirationDateTime,
      );
    } on FlutterAppAuthUserCancelledException {
      throw AuthCancelledException();
    } catch (e) {
      // flutter_appauth throws platform exceptions for network/config
      // issues too (e.g. bad issuer, unreachable discovery doc) — surface
      // those as a generic ServerException so the ErrorMapper/UI layer
      // can render something sensible instead of a raw platform error.
      throw ServerException(message: 'Keycloak login failed: $e');
    }
  }

  @override
  Future<TokenModel> refresh(String refreshToken) async {
    try {
      final result = await _appAuth.token(
        TokenRequest(
          AppConfig.keycloakClientId,
          AppConfig.keycloakRedirectUri,
          issuer: AppConfig.keycloakIssuer,
          refreshToken: refreshToken,
          scopes: AppConfig.keycloakScopes,
          grantType: 'refresh_token',
        ),
      );

      if (result.accessToken == null) {
        throw UnauthenticatedException('Refresh did not return a new access token.');
      }

      return TokenModel.fromAppAuthResponse(
        accessToken: result.accessToken!,
        // Keycloak may or may not rotate the refresh token depending on
        // realm settings (refresh token rotation). Fall back to the
        // existing one if a new one wasn't issued.
        refreshToken: result.refreshToken ?? refreshToken,
        idToken: result.idToken,
        accessTokenExpirationDateTime: result.accessTokenExpirationDateTime,
      );
    } catch (e) {
      // Any failure here (expired/revoked refresh token, network error,
      // realm session timeout) means the session cannot be silently
      // recovered — treat it as unauthenticated so the caller logs out.
      throw UnauthenticatedException('Token refresh failed: $e');
    }
  }

  @override
  Future<void> endSession({String? idToken}) async {
    try {
      await _appAuth.endSession(
        EndSessionRequest(
          idTokenHint: idToken,
          postLogoutRedirectUrl: AppConfig.keycloakEndSessionRedirectUri,
          issuer: AppConfig.keycloakIssuer,
        ),
      );
    } catch (_) {
      // Best-effort: Keycloak session termination failing (e.g. offline)
      // must never block local logout. Local token clearing always
      // happens regardless — see AuthRepositoryImpl.logout().
    }
  }
}
