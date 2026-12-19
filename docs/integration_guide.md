# Integration Guide — Samanvaya

This guide describes how all four team members integrate Flutter modules, shared services, mock implementations, and Serverpod `4.2.0` backend code without merge conflicts.

## 1. Calling Serverpod & Separating Service Types

The Serverpod client is initialized once in `samanvaya_flutter/lib/client.dart` (owned by **Member 1**):

```dart
late final Client client;

Future<void> initializeClient() async {
  client = Client(await serverUrl)
    ..connectivityMonitor = FlutterConnectivityMonitor()
    ..authSessionManager = FlutterAuthSessionManager();
  unawaited(client.auth.initialize());
}
```

Rules:
1. **Serverpod RPC calls** live only inside Member 1's shared service implementations (`lib/core/services/`), called through abstract interfaces (`PreferencesService`, `QuickPhraseService`, `AccessibilityProfileService`).
2. **Local AI, sensor & media services** (camera, detection, OCR, STT, TTS, haptics, 3D avatar, GPS, motion) stay behind local Dart interfaces — never add unnecessary Serverpod RPCs for on-device operations.
3. **External provider APIs** (weather API for Member 4) sit behind a typed adapter interface with timeout, stale-cache fallback, and zero committed API keys.
4. **Never** manually edit generated files (`samanvaya_client/lib/src/protocol/`, `samanvaya_server/lib/src/generated/`, `samanvaya_server/test/integration/test_tools/`).

## 2. Clean Bootstrap vs. App Shell Split

- **Member 1** owns `main.dart` bootstrap: initializes `client`, builds `AppDependencies` (real or mock services), and launches Member 4's root app shell widget.
- **Member 4** owns `lib/navigation/` (main navigation, app shell, tabs/drawer) and `lib/app/theme/` (shared accessibility & sensory-friendly theme).
- Neither edits the other's files without coordination — this avoids the #1 merge conflict in Flutter hackathon repos!

## 3. Developing Independently with Mocks (No DB or Cloud Required)

Member 1's shared mock services are **implemented and in-memory** (data resets on app restart). Serverpod RPC endpoints (`client.userPreferences`, `client.quickPhrase`) and real Serverpod-backed Flutter adapters (`ServerpodPreferencesService`, `ServerpodQuickPhraseService`, `ServerpodAccessibilityProfileService`) are **implemented** (Stages 5.4 & 5.5).

- **Default (mock mode):** `USE_MOCK_SERVICES=true` (or `AppConfig()` default) wires in-memory mocks so teammates can develop without a running server or PostgreSQL.
- **Real backend mode:** `--dart-define=USE_MOCK_SERVICES=false` (or `AppConfig(useMockServices: false)`) wires the real Serverpod-backed adapters reusing `client` from `lib/client.dart` (requires `initializeClient()` first, or passing `serverpodClient:` explicitly) and per-user isolated `SharedPreferencesAsync` caching via `LocalKeyValueStore`. Missing client throws `StateError`, and network/server errors never silently fall back to mocks.
- **Auth & cache isolation:** Listeners on `client.auth.authInfoListenable` clear previous in-memory state immediately on logout or user switch, discard stale in-flight async responses via a monotonic `_sessionEpoch` across all three adapters (including `A -> B -> A` switches), and namespace cache keys per `authUserId` (`samanvaya.prefs.user.<uuid>.v1`, `samanvaya.quick_phrases.user.<uuid>.v1`, `samanvaya.profile.user.<uuid>.v1`) vs guest keys. Guest preferences stay strictly separate from authenticated accounts and are **never** automatically transferred on sign-in. In-flight preference fetches/saves/resets use `_editRevision` so newer local edits are never overwritten. Authenticated quick-phrase mutations fail honestly when offline (no offline mutation queue yet). Only non-sensitive accessibility data is cached — never passwords, tokens, or precise location history.

```dart
// Mock mode (default during parallel development):
final deps = await AppDependencies.initializeForBootstrap();
addTearDown(deps.dispose); // releases ValueNotifiers & auth listeners

// Real backend mode (after initializeClient() in main.dart):
final realDeps = await AppDependencies.initializeForBootstrap(
  config: const AppConfig(useMockServices: false),
);

AppDependenciesScope(
  dependencies: deps,
  child: YourShellOrFeature(),
);

// Inside descendants:
final prefs = AppDependenciesScope.of(context).preferencesService;
final phrases = AppDependenciesScope.of(context).quickPhraseService;
final profile = AppDependenciesScope.of(context).accessibilityProfileService;
```

- Always call `dispose()` on `AppDependencies`, `PreferencesService`, and `QuickPhraseService` when tearing down owned instances.
- Use feature mocks (`MockCameraService`, `MockObjectDetectionService`, `MockOcrService`, `MockAnnouncementService`, `MockHapticFeedbackService`, `MockSpeechToTextService`, `MockCommunicationTtsService`, `MockSignRecognitionService`, `MockTextToSignService`, `MockSignAvatarService`, `MockLocationService`, `MockWeatherService`, `MockMotionSensorService`, `MockVisualScheduleService`) until real plugins/models are approved.
- Database migrations and Serverpod Cloud deployment are **not** required before Checkpoint 1 parallel feature development begins.

## 4. `UserPreferences` Optimistic Concurrency Sync

- UI & local alert engines always read cached local preferences immediately (offline-first).
- Local cache tracks `preferences`, `baseServerVersion`, and `isDirty`.
- On sign-in / reconnect:
  - No server row -> insert with `expectedVersion: null` (`version = 1`).
  - Clean local (`isDirty == false`) -> adopt server row.
  - Dirty local + matching `baseServerVersion` -> update & increment `version`.
  - Version conflict -> **preserve unsynced local edits** and prompt the user with both local and server snapshots.
- Warn users before disabling all three alert channels simultaneously.

## 5. Branch & Pull Request Workflow

```mermaid
flowchart LR
  M2["feature/member-2"] -->|"PR after sync"| INT["integration"]
  M3["feature/member-3"] -->|"PR after sync"| INT
  M4["feature/member-4"] -->|"PR after sync"| INT
  INT -->|"Tested builds only"| MAIN["main"]
```

1. Sync with `origin/integration` before opening a PR:
   ```sh
   git fetch origin
   git merge origin/integration
   ```
2. Keep commits small, focused, and inside your owned paths.
3. Never force-push `main`, `integration`, or teammates' branches.
4. Do not commit `.env`, `passwords.yaml`, raw media, transcripts, or unapproved dependency changes.
5. Member 1 reviews and merges PRs into `integration`, and merges only tested `integration` builds into `main`.

## 7. Device Plugins: Camera Lifecycle, Permissions, TTS & Platforms (Stage 5.3.1)

Shared native plugins installed by Member 1 (`samanvaya_flutter/pubspec.yaml`):
- `camera: 0.12.2` (shared: Members 2 & 3)
- `flutter_tts: 4.2.5` (shared: Members 2 & 3)
- `google_mlkit_text_recognition: 1.0.3` (Member 2 OCR)
- `tflite_flutter: 0.12.1` (Member 2 on-device object & person detection runtime)

### Platform Requirements & Permissions Configured
- **Android:** `minSdk = 26` (`android/app/build.gradle.kts`); `INTERNET` (for release Open-Meteo & Serverpod requests), `CAMERA`, `VIBRATE`, foreground-only `ACCESS_COARSE_LOCATION` & `ACCESS_FINE_LOCATION`, optional `<uses-feature android:name="android.hardware.camera" android:required="false"/>`, and `<queries>` `android.intent.action.TTS_SERVICE` (`AndroidManifest.xml`).
- **iOS:** Deployment target `15.0` (already set in `project.pbxproj`); `NSCameraUsageDescription` and foreground-only `NSLocationWhenInUseUsageDescription` (`Info.plist`).
- **Not added yet:** `RECORD_AUDIO` / `NSMicrophoneUsageDescription` / `NSSpeechRecognitionUsageDescription` (add during Member 3 STT integration). Background location permissions (`ACCESS_BACKGROUND_LOCATION`, `NSLocationAlways*`) are intentionally **not** added.
- **iOS `geolocator` background-permission bypass:** Because Samanvaya uses foreground-only location, build iOS releases with `BYPASS_PERMISSION_LOCATION_ALWAYS=1 flutter build ios` (Swift Package Manager) or add `BYPASS_PERMISSION_LOCATION_ALWAYS=1` to `GCC_PREPROCESSOR_DEFINITIONS` for the `geolocator_apple` target (CocoaPods) so Apple review does not require `NSLocationAlwaysAndWhenInUseUsageDescription`.

### Camera Lifecycle Rules (Members 2 & 3)
- Only **one** active `CameraController` should hold the camera hardware at a time.
- Pause/dispose camera resources on `AppLifecycleState.inactive` / `paused`, and re-initialize safely on `resumed` while the feature screen is visible.
- Release the camera completely when navigating away from `/blind-assistance` or `/sign-communication` so the other module can claim it cleanly.
- Never save raw camera frames to disk or PostgreSQL by default.

### Permission Handling Rules
- Request camera permission only when the user opens/starts a live camera feature (never at cold startup or in guest demo mode).
- Distinguish **denied** (show retry prompt) from **permanently denied** (offer guidance to OS settings + fallback to Demo/Mock mode).
- Keep all UI accessible with clear status banners when hardware or permissions are unavailable.

### TTS Coordination Rules (Members 2, 3 & 4 — Stage 5.5.1)
All speech output across Samanvaya shares the single **`SpeechCoordinator`** instance exposed on `AppDependenciesScope.of(context).speechCoordinator` (never instantiate `FlutterTts()` directly in feature modules):
- **Member 2 (`AnnouncementService` — automatic obstacle/person/OCR alerts):**
  ```dart
  if (!prefs.state.value.current.audioAlertsEnabled) return;
  await speech?.speak(
    SpeechRequest(
      owner: SpeechOwner.blindAssistance,
      text: message,
      priority: SpeechPriority.automatic,
      interrupt: isUrgentObstacle,
      locale: prefs.state.value.current.voiceLocale ??
          prefs.state.value.current.preferredLanguage,
    ),
  );
  // In screen/controller dispose():
  await speech?.stopForOwner(SpeechOwner.blindAssistance);
  ```
- **Member 3 (`CommunicationTtsService` — explicit sign-to-speech & typed output):**
  ```dart
  await speech?.speak(
    SpeechRequest(
      owner: SpeechOwner.signCommunication,
      text: message,
      priority: SpeechPriority.explicit, // preempts automatic alerts
      locale: prefs.state.value.current.voiceLocale ??
          prefs.state.value.current.preferredLanguage,
    ),
  );
  // In screen/controller dispose():
  await speech?.stopForOwner(SpeechOwner.signCommunication);
  ```
- **Member 4 (AAC quick-phrase board — explicit user speech, NEVER gated by `audioAlertsEnabled`):**
  ```dart
  // Always speak explicit AAC phrases even when audioAlertsEnabled is false!
  await speech?.speak(
    SpeechRequest(
      owner: SpeechOwner.aacCommunication,
      text: phrase.phraseText,
      priority: SpeechPriority.explicit,
      locale: phrase.locale,
    ),
  );
  // In navigation shell on tab/route change:
  await speech?.onActiveModuleChanged(nextSpeechOwnerOrNull);
  ```
- **Rules:** Use `SpeechPriority.explicit` only for direct user-initiated speech; use `SpeechPriority.automatic` for background alerts. Automatic announcements never interrupt explicit speech (`SpeechOutcome.skippedBusy`). Stop active speech on screen exit with `stopForOwner(...)`, and notify `onActiveModuleChanged(...)` when switching navigation modules — once called, delayed automatic announcements from inactive modules return `SpeechOutcome.skippedInactiveModule` (`SpeechOwner.system` and direct `explicit` speech remain allowed). Active speech text is ephemeral in memory only and is never persisted or logged.
- **Native callback limitation (`flutter_tts 4.2.5`):** Platform callbacks (`speak.onStart`, `speak.onComplete`, `speak.onCancel`, `speak.onError`) carry **no utterance ID**. Calling `stop()` before replacement utterances and guarding with monotonic tokens blocks stale callbacks arriving during preemption, stopping, setup, and disposal; however, a severely delayed native callback fired *after* a replacement `engine.speak()` has already started cannot be distinguished from the replacement utterance in Dart. Verify real callback timing on physical Android/iOS devices during integration.

### 3D Sign-Language Avatar Rendering, Security & Licensing (Stage 5.3.2 — Member 3)

Shared packages installed (`samanvaya_flutter/pubspec.yaml`):
- `web: 1.1.1` (direct `>=1.1.0 <1.1.2`, BSD-3-Clause; previously transitive at `1.1.2`; `sdk: ^3.4.0`)
- `webview_flutter: 4.13.1` (direct `>=4.10.0 <4.14.0`, BSD-3-Clause; `sdk: ^3.8.0`, `flutter: >=3.32.0`; endorsed Android `4.14.1`, platform interface `2.15.1`, WKWebView `3.27.2` on local Flutter `3.50.3` — CI Flutter `3.44.4` resolves a `3.26.x`/earlier `webview_flutter_wkwebview` when running `flutter pub get`)

**Platform-specific rendering strategy (conditional imports):**
- **Web (Flutter Web / Serverpod App Studio):** `webview_flutter` does **not** support Web. Render Three.js inside an `HtmlElementView` communicating via typed `package:web` JS interop (`postMessage` / event listener).
- **Android / iOS / macOS:** Render bundled local HTML + Three.js inside `webview_flutter` using a dedicated `JavaScriptChannel` bridge (`playToken`, `pause`, `resume`, `stop`, `setReducedMotion`, `onStateChanged`).
- **Linux / Windows / WebGL unavailable:** Render an accessible `unsupportedFallback` view showing clear text, sign gloss badge, and playback progress (never crash).

**Offline & asset loading rules:**
- **Bundle locally for offline reliability** — do **not** depend on external CDNs (e.g., `unpkg`, `jsdelivr`) for Three.js or avatar models at runtime.
- `assets/avatar/` and `assets/sign_animations/` currently contain only `.gitkeep` and are **intentionally not declared in `pubspec.yaml` yet**. Add declarations only once real licensed files exist.
- On mobile, load local HTML/GLB/animation assets safely via `loadFlutterAsset(...)` (or an in-app loopback/local bundle compatible with WebView CORS rules for ES modules & `.glb` binary fetches — test on physical Android/iOS devices).

**Security restrictions:**
- Disable arbitrary external navigation (`NavigationDelegate` blocks non-local `http:`/`https:` navigation).
- Validate all Dart↔JS bridge payloads with strict allowlisted commands and schema checks — never pass raw user text to `eval(...)` or unescaped HTML.
- Keep `window.postMessage` listeners scoped to expected origins/message types on Web.
- Restrict WebView JavaScript to `JavaScriptMode.unrestricted` **only** for the bundled local avatar page (never for arbitrary user/remote URLs).

**Separate licensing verification (required before committing assets):**
- **`web` & `webview_flutter`:** BSD-3-Clause (verified).
- **Three.js:** MIT License (include copyright + license notice when bundled locally).
- **3D Avatar model(s) (GLB/GLTF/VRM):** **Pending Member 3 verification** — confirm redistribution, modification, and attribution terms (e.g., CC-BY vs. restricted commercial/hackathon terms).
- **ISL animation clips:** **Pending Member 3 verification** — confirm authorship/source license and attribution; never claim complete ISL grammar or open-ended vocabulary coverage.

### Environmental Location, Weather (Open-Meteo), Motion & Local Persistence (Stage 5.3.3 — Member 4)

Shared packages installed (`samanvaya_flutter/pubspec.yaml`):
- `geolocator: 14.2.0` (MIT; foreground-only location for Member 4 `LocationService`)
- `http: 1.7.0` (direct `^1.6.0`, BSD-3-Clause; promoted from transitive for `WeatherService`)
- `sensors_plus: 7.1.1` (BSD-3-Clause; optional `MotionSensorService`)
- `shared_preferences: 2.5.6` (BSD-3-Clause; local cache for guest preferences & local-first visual schedules — prefer `SharedPreferencesAsync` or `SharedPreferencesWithCache` for new code)

**Foreground-only permissions configured:**
- **Android:** `INTERNET`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION` (no `ACCESS_BACKGROUND_LOCATION`; no duplicate declarations).
- **iOS:** `NSLocationWhenInUseUsageDescription` only (no `NSLocationAlways*`; use `BYPASS_PERMISSION_LOCATION_ALWAYS=1` during iOS builds).

**Open-Meteo weather API evaluation:**
- **Cost & API key:** Free for **non-commercial** use (hackathon/education/personal projects); **no API key required** (no secrets to commit). Commercial apps with ads/subscriptions require a paid Open-Meteo plan + API key (`customer-api.open-meteo.com`).
- **Rate limits (free tier, per IP):** 600 calls/min · 5,000 calls/hr · 10,000 calls/day.
- **Attribution license:** **CC BY 4.0** — must display clear attribution to Open-Meteo (and link to license) near weather data in the UI.
- **Endpoint hygiene:** Enforce HTTPS, request timeout (e.g., 8s), short-lived in-memory caching, and graceful `isStale: true` fallback on failure.

**Privacy, permission denial & offline fallback:**
- **No precise location history:** Keep GPS coordinates ephemeral in memory inside `LocationService`; do **not** persist coordinates to `shared_preferences` or PostgreSQL by default.
- **Permission denied / service disabled:** Return `denied`, `deniedForever`, or `serviceDisabled` cleanly; keep Environmental & Accessibility screens usable with retry/settings guidance and mock/demo scenarios.
- **Offline fallback:** Return last short-lived in-memory `WeatherReport` (`isStale: true`) or clear offline error state; `RuleBasedEnvironmentalAlertService` and local visual schedules remain 100% functional offline.
- **Optional motion sensing:** Check `MotionSensorService.isAvailable()` first and degrade cleanly to unavailable on web/desktop/emulators without sensors.

### Supported Platforms Matrix

| Capability | Android (`26+`) | iOS (`15.0+`) | Web | Desktop (macOS/Win/Linux) |
| --- | --- | --- | --- | --- |
| `camera` | Supported (physical device) | Supported (physical device) | Supported (browser API) | Mock/unavailable |
| `flutter_tts` | Supported | Supported | Supported | macOS/Windows supported |
| `google_mlkit_text_recognition` | Supported | Supported | Unavailable (use mock) | Unavailable (use mock) |
| `tflite_flutter` | Supported (`26+`) | Supported (physical device recommended) | Unavailable (use mock) | Supported (runtime) |
| `geolocator` (foreground) | Supported | Supported | Supported (browser geolocation) | Supported (OS dependent) |
| `http` (Open-Meteo) | Supported | Supported | Supported (CORS OK) | Supported |
| `sensors_plus` (optional) | Supported | Supported | Partial (browser-gated) | Unavailable (use mock) |
| `shared_preferences` | Supported | Supported | Supported | Supported |
| Haptics (`FlutterHapticFeedbackService`) | Supported | Supported | Safe no-op | Safe no-op |

> **Verification note:** `flutter_tts`, `camera`, `google_mlkit_text_recognition`, and `tflite_flutter` require real-device/emulator testing for native runtime verification. Web preview & unit tests continue using mock/unavailable services.

## 8. Local Preview & Validation Checklist

- Use **Serverpod App Studio** to preview the app and inspect logs.
- Run before opening a PR:
  ```sh
  dart pub get
  dart analyze
  dart format --output=none --set-exit-if-changed .
  ```
- Run server tests when backend files change:
  ```sh
  cd samanvaya_server
  dart test
  ```

## 9. Member 4 Interactive GPS Enhancement Handoff (Phase A)

- **Approved shared dependencies** (added by Member 1; verify no extra overrides):
  - `samanvaya_flutter/pubspec.yaml`: `flutter_map: ^8.4.0`, `latlong2: ^0.10.1`
  - `samanvaya_server/pubspec.yaml`: `http: ^1.6.0`
- **Secret setup (server-side only — never in Flutter or Git):**
  - Local dev: add `openRouteServiceApiKey: "<your-key>"` under `development:` in gitignored `samanvaya_server/config/passwords.yaml`.
  - Serverpod Cloud: run `serverpod cloud password set openRouteServiceApiKey <value>` (which exposes `SERVERPOD_PASSWORD_openRouteServiceApiKey` → `session.passwords['openRouteServiceApiKey']`) — or set `SERVERPOD_PASSWORD_openRouteServiceApiKey` via the Serverpod Cloud Console environment secrets — then redeploy. Never commit the key.
- **Live upstream hosts (HeiGIT migration completed):**
  - Directions v2 GeoJSON: `https://api.heigit.org/openrouteservice/v2/directions/{profile}/geojson`
  - Pelias Geocoding v1: `https://api.heigit.org/pelias/v1/search`
- **Implemented GPS navigation feature files (`enhancement/member-4-interactive-gps`):**
  - `samanvaya_flutter/lib/features/environmental/models/navigation_models.dart`
  - `samanvaya_flutter/lib/features/environmental/services/navigation_position_stream.dart`
  - `samanvaya_flutter/lib/features/environmental/providers/navigation_controller.dart`
  - `samanvaya_flutter/lib/features/environmental/widgets/{interactive_location_map,navigation_search_panel,route_navigation_panel,gps_guidance_panel}.dart`
  - `samanvaya_flutter/lib/features/environmental/screens/environmental_screen.dart`
- **Required UX & policy safeguards:**
  - Display `© OpenStreetMap contributors` on the map and `route.attribution` next to route and search results.
  - Send a descriptive custom `User-Agent` on native tile requests (note: browsers ignore custom `User-Agent` on Flutter Web).
  - Never implement keystroke autocomplete against public Nominatim; live mode uses authenticated Serverpod Pelias (`geocoding.searchPlaces`).
  - Display `route.accessibilityNotice` clearly for `RoutingMode.wheelchair` — never claim routes are certified accessible or obstacle-free.
  - Display the assistive-guidance disclaimer (not a replacement for mobility aids or professional assistance).
  - Disclose transiently before routing that origin/destination coordinates are sent to HeiGIT OpenRouteService to calculate the route (never saved locally or in PostgreSQL).
  - Prompt guests cleanly to sign in for live search & routes (`auth_required`).
  - Support high contrast, `textScale`, `reduceMotion`, accessible text step list, and explicit `SpeechCoordinator` (`SpeechOwner.environmental`) read-aloud.
  - **Quota limitation:** `PerUserRoutingRateLimiter` and the geocoding cache are in-memory per server process; multi-instance horizontal scaling requires a distributed backing store (e.g., Redis).
