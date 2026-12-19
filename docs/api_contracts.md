# API Contracts — Samanvaya

This document tracks Serverpod RPC endpoints and data transfer objects (DTOs) exposed from `samanvaya_server` to `samanvaya_flutter` via the generated `samanvaya_client`.

## 1. Existing Baseline Endpoints

| Client Accessor | Server Class | File | Auth | Methods |
| --- | --- | --- | --- | --- |
| `client.greeting` | `GreetingEndpoint` | `samanvaya_server/lib/src/greetings/greeting_endpoint.dart` | Starter sample | `Future<Greeting> hello(Session session, String name)` |
| `client.emailIdp` | `EmailIdpEndpoint` | `samanvaya_server/lib/src/auth/email_idp_endpoint.dart` | Built-in Serverpod Auth IDP | Inherited from `EmailOtpIdpBaseEndpoint` |
| `client.jwtRefresh` | `JwtRefreshEndpoint` | `samanvaya_server/lib/src/auth/jwt_refresh_endpoint.dart` | Built-in Serverpod Auth Core | Inherited from `RefreshJwtTokensEndpoint` |

### Existing Baseline DTOs

| Model | File | Fields |
| --- | --- | --- |
| `Greeting` | `samanvaya_server/lib/src/greetings/greeting.spy.yaml` | `message: String`, `author: String`, `timestamp: DateTime` |

> Built-in Relic web routes (such as `/assets/assets/config.json` and static fallback handling) are configured in `samanvaya_server/lib/server.dart`.

## 2. How Endpoints Map to `samanvaya_client`

- Endpoint classes extend `Endpoint` and end with the `Endpoint` suffix (e.g., `GreetingEndpoint` becomes `client.greeting`).
- All public methods accept `Session session` as their first server-side parameter; Serverpod omits `session` in the generated client method signature.
- Every parameter and return type must be a Serverpod-serializable type (primitives, `DateTime`, `UuidValue`, collections, or `.spy.yaml` models).
- After changing any endpoint or `.spy.yaml` model, regenerate `samanvaya_client` before updating Flutter callers.

## 3. Contract Template (Copy per Endpoint)

```markdown
### <EndpointName> (`client.<accessor>`)
- **Owner:** Member X (`features/<module>/`)
- **Server file:** `samanvaya_server/lib/src/<path>/<endpoint>.dart`
- **Authentication required:** Yes | No
- **Methods:**
  - `methodName(param: Type) -> ReturnType`
    - **Behavior:** <TBD>
    - **Validation / errors:** <TBD>
- **Status:** Draft | Agreed | Implemented
```

## 4. Planned Feature API Contracts (Placeholder)

No Samanvaya feature-specific endpoints have been defined yet.

### Member 2 Module Endpoints
- _TBD_

### Member 3 Module Endpoints
- _TBD_

### Member 4 Module Endpoints
- _TBD_
