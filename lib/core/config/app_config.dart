/// Centralized runtime configuration for DeliveryHub.
///
/// Every value below is an integration placeholder, not a real credential.
/// This file exists so the Backend / Keycloak / API-Connect teams have a
/// single, obvious place to plug in real values before this POC becomes a
/// real app.
///
/// TODO(BACKEND): Confirm which environment (dev/staging/prod) this POC
/// should point to, and whether config should move to --dart-define /
/// build flavors instead of being hardcoded here.
class AppConfig {
  AppConfig._();

  // ---------------------------------------------------------------------
  // Keycloak / OpenID Connect
  // ---------------------------------------------------------------------

  /// TODO(KEYCLOAK): Provide the Keycloak issuer URL, e.g.
  /// https://auth.example.com/realms/deliveryhub
  /// Must be the full issuer (includes the realm path) — flutter_appauth
  /// uses it to discover /.well-known/openid-configuration.
  static const String keycloakIssuer =
      'https://TODO-KEYCLOAK-HOST/realms/TODO-REALM';

  /// TODO(KEYCLOAK): Confirm the realm name (also embedded in the issuer
  /// above — kept separate here for readability / logging purposes only).
  static const String keycloakRealm = 'TODO-REALM';

  /// TODO(KEYCLOAK): Provide the public (mobile) client ID.
  /// Must be a public client — no client secret is used or stored in this
  /// app, by design (Authorization Code + PKCE).
  static const String keycloakClientId = 'delivery-hub-mobile';

  /// TODO(KEYCLOAK): Confirm the redirect URI registered on the Keycloak
  /// client. Must match the custom scheme configured natively on Android
  /// (AndroidManifest.xml) and iOS (Info.plist) — see README.
  static const String keycloakRedirectUri =
      'com.deliveryhub.app://oauthredirect';

  /// TODO(KEYCLOAK): Confirm if a separate post-logout / end-session
  /// redirect URI is required.
  static const String keycloakEndSessionRedirectUri =
      'com.deliveryhub.app://oauthredirect/logout';

  /// TODO(KEYCLOAK): Confirm the scopes required. `openid` is mandatory for
  /// OIDC; `profile`/`email` expose user info; `offline_access` is commonly
  /// required to receive a refresh token.
  static const List<String> keycloakScopes = [
    'openid',
    'profile',
    'email',
    'offline_access',
  ];

  // ---------------------------------------------------------------------
  // IBM API Connect (API Gateway)
  // ---------------------------------------------------------------------

  /// TODO(API_CONNECT): Provide the API Connect gateway base URL that
  /// Flutter should call. Flutter never talks to backend services
  /// directly — every request goes through this gateway.
  static const String apiGatewayBaseUrl =
      'https://TODO-API-CONNECT-GATEWAY/deliveryhub/v1';

  /// TODO(API_CONNECT): Confirm whether the gateway expects an additional
  /// subscription/API key header (common in API Connect) alongside the
  /// Bearer token, e.g. `X-IBM-Client-Id`. Left null on purpose — never
  /// hardcode secrets in the app; inject via secure config if required.
  static const String? apiConnectClientIdHeader = null; // e.g. 'X-IBM-Client-Id'
  static const String? apiConnectClientId = null; // TODO(API_CONNECT)

  /// TODO(API_CONNECT): Confirm the expected `aud` (audience) claim so the
  /// gateway/backend can validate tokens minted for this client are being
  /// used against the correct API product/plan.
  static const String expectedAudience = 'TODO-API-CONNECT-AUDIENCE';

  // ---------------------------------------------------------------------
  // Networking
  // ---------------------------------------------------------------------

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 15);

  /// Guardrail against infinite refresh loops on a single request.
  static const int maxRefreshRetriesPerRequest = 1;
}
