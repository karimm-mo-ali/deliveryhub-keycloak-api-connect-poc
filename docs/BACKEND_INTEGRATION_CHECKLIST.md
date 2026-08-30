# Backend Integration Checklist

DeliveryHub is a Flutter-side POC. Everything below is required from the
Backend, Keycloak/IAM, and API Connect teams before this app can be pointed
at real infrastructure. Every item is also marked with a `TODO(...)`
comment at its exact usage site in the code — this file is the consolidated
version for a kickoff conversation.

## 1. Keycloak

| # | Item | Where it's used |
|---|------|------------------|
| 1 | Issuer URL (`https://<host>/realms/<realm>`) | `lib/core/config/app_config.dart` → `keycloakIssuer` |
| 2 | Realm name | `keycloakRealm` |
| 3 | Public **mobile** client ID (must be a public client — no secret) | `keycloakClientId` |
| 4 | Registered redirect URI(s) for the mobile client | `keycloakRedirectUri` — must match the custom scheme configured natively (see §4) |
| 5 | Post-logout / end-session redirect URI, if required | `keycloakEndSessionRedirectUri` |
| 6 | Confirmed scopes (`openid`, `profile`, `email`, `offline_access`?) | `keycloakScopes` |
| 7 | Confirm refresh token rotation is enabled/disabled for this client (affects whether a new refresh token is issued on every refresh) | `KeycloakAuthDataSourceImpl.refresh()` |
| 8 | Confirm where roles/scopes live: token claims (`realm_access.roles`, `resource_access.<client>.roles`) vs. a dedicated `/profile` API field | `features/profile` |
| 9 | Confirm access token lifetime (used only for UX — proactive refresh on app start) | — |

## 2. IBM API Connect (Gateway)

| # | Item | Where it's used |
|---|------|------------------|
| 1 | Gateway base URL for this API product | `AppConfig.apiGatewayBaseUrl` |
| 2 | Whether an additional subscription/API key header is required alongside the Bearer token (e.g. `X-IBM-Client-Id`) | `AppConfig.apiConnectClientIdHeader` / `apiConnectClientId`, applied in `AuthInterceptor.onRequest` |
| 3 | Expected `aud` (audience) claim the gateway validates against | `AppConfig.expectedAudience` |
| 4 | Confirm the gateway (not Flutter) performs JWT signature/expiry validation, authorization policy enforcement, and rate limiting | Documented in README §"Responsibilities" |
| 5 | Rate-limit response contract — does 429 include `Retry-After` / a `retry_after` body field? | `ErrorMapper._extractRetryAfter` |

## 3. Backend APIs (behind the gateway)

| # | Item | Where it's used |
|---|------|------------------|
| 1 | `GET /profile` response contract (field names for id/username/email/roles/scopes) | `features/profile/data/models/user_model.dart` |
| 2 | `GET /orders` response contract (list shape, pagination?) | `features/orders/data/models/order_model.dart` |
| 3 | `GET /orders/{id}` response contract | same |
| 4 | `POST /orders` request/response contract | same, `toCreateJson()` |
| 5 | Standard error envelope shape across all endpoints (e.g. `{ "message": "...", "errors": {...} }`) — needed so client-side error messages are accurate | `ErrorMapper._extractMessage` / `_extractFieldErrors` |
| 6 | Full list of valid `order.status` values | `OrderModel._statusFromString` |
| 7 | Confirm which endpoints are protected by which roles/scopes, so the Flutter team can reproduce the "insufficient role → 403" demo scenario predictably | Demo scenario #4 |

## 4. Native platform configuration (needed once, by whoever runs `flutter create .`)

- **Android** (`android/app/src/main/AndroidManifest.xml`): register the redirect URI's custom scheme as an intent filter, and pass it to `flutter_appauth` via the `appAuthRedirectScheme` manifest placeholder in `android/app/build.gradle`.
- **iOS** (`ios/Runner/Info.plist`): add `CFBundleURLTypes` with the same custom scheme.

Both must exactly match `AppConfig.keycloakRedirectUri`.

## 5. Security sign-off

- Confirm PKCE (S256) is enforced on the Keycloak client (public clients should reject plain `code_verifier` or missing PKCE).
- Confirm the mobile client has **no client secret** configured server-side (it must be a public client, matching what this app assumes).
- Confirm token lifetimes are appropriate for a mobile app (short-lived access token + longer-lived, rotated refresh token).
