# DeliveryHub — Flutter POC

A Flutter POC demonstrating the **Flutter-side** integration of **Keycloak**
(OAuth 2.0 / OpenID Connect, Authorization Code + PKCE) and **IBM API
Connect** (API Gateway), built as an interview/technical demo. UI is kept
intentionally simple — the focus is authentication correctness, token
lifecycle handling, and Clean Architecture.

## Project purpose

Show, end-to-end on the mobile client:

1. A secure, secret-free OAuth2/OIDC login against Keycloak.
2. Every request to the backend going through an IBM API Connect gateway
   with a bearer token attached.
3. Correct, race-free handling of token expiry (401 → refresh → retry)
   and authorization failures (403 → surfaced, never "fixed" by a refresh).
4. Clean Architecture + BLoC/Cubit, so the auth and networking logic is
   testable in isolation from widgets.

## Architecture

```
lib/
  core/                  # cross-cutting: config, network, error, storage, DI, theme, routing
  features/
    auth/
      data/              # Keycloak datasource (flutter_appauth), repository impl, models
      domain/             # entities, repository contract, use cases
      presentation/       # AuthCubit/AuthState, LoginPage
    profile/
      data/ domain/ presentation/
    orders/
      data/ domain/ presentation/
```

Each feature follows `data → domain → presentation`, with dependencies
pointing inward: `presentation` depends on `domain`, `data` implements
`domain` contracts, and nothing in `domain` imports Flutter or Dio. This is
what lets `AuthCubit`, `ErrorMapper`, and `TokenRefreshCoordinator` be unit
tested with no widget/network setup at all (see `test/`).

State management is **BLoC/Cubit** (`flutter_bloc`); dependency injection is
a manual **get_it** setup in `core/di/injection_container.dart` (chosen
over `injectable` codegen so the wiring — especially the two-step
Dio ⇄ AuthRepository relationship — stays explicit and readable).

## Keycloak's role

Keycloak is the OpenID Connect provider. Flutter runs the **Authorization
Code + PKCE** flow via `flutter_appauth`, which opens the system
browser/custom tab, handles the PKCE `code_verifier`/`code_challenge`
automatically, and exchanges the returned code for tokens. **No client
secret is ever used or stored in this app** — the Keycloak client must be
configured as public.

## IBM API Connect's role

API Connect is the gateway every API call goes through:

```
Flutter → IBM API Connect → Backend APIs
```

Flutter only knows the gateway's base URL (`AppConfig.apiGatewayBaseUrl`)
and attaches `Authorization: Bearer <access_token>` to every request. This
app does **not** configure API Connect — it only consumes it. API Connect
/ the backend are responsible for:

- JWT signature and expiry validation
- Authorization policy enforcement (role/scope checks per endpoint)
- Rate limiting
- Routing to the correct backend service
- API versioning

## Flutter responsibilities vs. Backend responsibilities

| Flutter | Backend / API Connect / Keycloak |
|---|---|
| Run the OIDC login flow (Authorization Code + PKCE) | Issue and validate tokens |
| Store tokens securely (`flutter_secure_storage`) | Enforce roles/scopes per endpoint (403 when insufficient) |
| Attach `Authorization: Bearer <token>` to every request | Rate limit, route, version APIs |
| Refresh the access token on 401, once, via a single-flight lock | Rotate/revoke refresh tokens per realm policy |
| Map every network/API error to a UI-safe `Failure` | Return a consistent error envelope (see checklist) |
| Never expose `DioException` to the UI | Never require a client secret from a public mobile client |

## Authentication flow

1. `LoginPage` → `AuthCubit.login()` → `LoginUseCase` → `AuthRepository.login()`
2. `AuthRepositoryImpl` delegates to `KeycloakAuthDataSource.login()`, which
   calls `flutter_appauth`'s `authorizeAndExchangeCode` — PKCE-protected,
   system-browser based.
3. On success, tokens are persisted via `TokenStorageService`
   (`flutter_secure_storage`), and `AuthCubit` emits `AuthAuthenticated`.
4. On app start, `AppRoot` calls `AuthCubit.restoreSession()`, which reads
   stored tokens; if the access token is expired but a refresh token
   exists, it proactively refreshes rather than waiting for the first API
   call to fail.

## Token refresh flow (401)

Implemented in `AuthInterceptor` (Dio) + `TokenRefreshCoordinator`:

1. Any request gets a 401.
2. The interceptor asks `TokenRefreshCoordinator.refresh(...)` to run a
   refresh.
3. It saves the new tokens, retries the **original** request exactly once
   (guarded by a `retried` flag in `RequestOptions.extra` to prevent
   infinite loops), and resolves the original caller with the retried
   response.
4. If the refresh itself fails (refresh token expired/revoked), local
   session state is cleared and `SessionExpiryNotifier` fires —
   `AuthCubit` is subscribed to this and flips the whole app to
   `AuthUnauthenticated`, landing the user back on `LoginPage`.

## 401 vs. 403

- **401 Unauthenticated** — the access token is missing/expired/invalid.
  The interceptor treats this as *recoverable*: try a refresh, retry once.
- **403 Forbidden** — the token is valid, but the user lacks the
  role/scope required. The interceptor **never** attempts a refresh for a
  403 — a new access token wouldn't grant a permission the user doesn't
  have. It's surfaced directly as a `ForbiddenFailure`.

## Concurrent refresh handling

If 5 requests all hit 401 within milliseconds of each other, only **one**
actually calls the Keycloak token endpoint. `TokenRefreshCoordinator` holds
an in-flight `Completer`; every caller that shows up while a refresh is
already running awaits that same `Completer` instead of starting a new
one. See `test/core/token_refresh_coordinator_test.dart` for a test that
proves this with 5 concurrent callers and an execution counter.

## Demo scenarios covered

1. Login through Keycloak — `LoginPage` → `AuthCubit.login()`
2. Authenticated API request — `ProfilePage`/`OrdersPage` via the shared
   `Dio` instance with `AuthInterceptor` attached
3. Expired access token → refresh → retry — `AuthInterceptor.onError` (401 path)
4. Valid token but insufficient role → 403 — `AuthInterceptor.onError` (403 path, `ForbiddenFailure` surfaced in the UI)
5. Multiple simultaneous 401s → only one refresh — `TokenRefreshCoordinator`
6. Refresh token failure → logout — `AuthRepositoryImpl.refreshTokens()` clears storage + `SessionExpiryNotifier` → `AuthCubit`
7. Network/API failure — `ErrorMapper` (timeouts, connection errors, 5xx) surfaced as `Failure`s with retry affordances in `ProfilePage`/`OrdersPage`

## Error handling

All Dio/HTTP errors are converted by `ErrorMapper` (the **only** place in
the app that inspects `DioException` or status codes) into a `Failure`
before reaching a cubit. Covered: 400, 401, 403, 404, 409, 422 (with
field-level errors), 429 (with retry-after), 500, 502/503, timeouts, and
generic network errors.

## Setup instructions

This POC was authored without a local Flutter SDK available in the build
environment, so it has **not** been run through `flutter create`,
`flutter pub get`, `flutter analyze`, or `flutter test` yet. To run it:

```bash
# 1. Scaffold native platform folders (android/, ios/) into this project
flutter create . --project-name delivery_hub --org com.deliveryhub

# 2. Install dependencies
flutter pub get

# 3. Configure the Keycloak redirect URI natively
#    Android: android/app/build.gradle → manifestPlaceholders
#      appAuthRedirectScheme: "com.deliveryhub.app"
#    iOS: ios/Runner/Info.plist → add a CFBundleURLTypes entry for
#      the same scheme.
#    (Must match AppConfig.keycloakRedirectUri exactly.)

# 4. Fill in lib/core/config/app_config.dart with real Keycloak/API Connect
#    values — see docs/BACKEND_INTEGRATION_CHECKLIST.md for the full list.

# 5. Analyze and test
flutter analyze
flutter test

# 6. Run
flutter run
```

## Backend information required

See [`docs/BACKEND_INTEGRATION_CHECKLIST.md`](docs/BACKEND_INTEGRATION_CHECKLIST.md)
for the full list of Keycloak, API Connect, and backend-API items needed
before this POC can point at real infrastructure.
