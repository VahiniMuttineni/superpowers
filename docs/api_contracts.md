# API & Service Contracts — Samanvaya

> **Status:** Stage 5.5.1 Shared TTS Playback Coordinator Complete (branch: `integration`).
>
> Member 1's shared Flutter interfaces/mocks, Serverpod database models/migrations (`20261219100158768-preferences-and-quick-phrases`), authenticated Serverpod RPC endpoints (`UserPreferencesEndpoint`, `QuickPhraseEndpoint`), and real Serverpod-backed Flutter service adapters (`ServerpodPreferencesService`, `ServerpodQuickPhraseService`, `ServerpodAccessibilityProfileService` backed by `LocalKeyValueStore` / `SharedPreferencesAsync`) are implemented. `AppConfig(useMockServices: false)` (or `--dart-define=USE_MOCK_SERVICES=false`) wires the real adapters without silently falling back to mocks. `main.dart` wiring to Member 4's `SamanvayaHomeShell` remains pending.

## 1. Contract Classification Legend

| Kind | Where It Runs | Transport |
| --- | --- | --- |
| **Serverpod RPC** | `samanvaya_server` + PostgreSQL | Generated `samanvaya_client` (HTTP/WebSocket) |
| **Local Dart Interface** | On-device inside `samanvaya_flutter` | In-process Dart calls / streams (no Serverpod RPC) |
| **External Provider API** | Third-party weather/geocoding API (optional) | Direct HTTPS adapter with timeout, fallback & no secret committed |

## 2. Existing Baseline Serverpod RPC Endpoints (Preserved)

| Client Accessor | Server Class | File | Auth | Methods |
| --- | --- | --- | --- | --- |
| `client.greeting` | `GreetingEndpoint` | `samanvaya_server/lib/src/greetings/greeting_endpoint.dart` | Starter | `Future<Greeting> hello(Session session, String name)` |
| `client.emailIdp` | `EmailIdpEndpoint` | `samanvaya_server/lib/src/auth/email_idp_endpoint.dart` | Built-in Auth IDP | Inherited from `EmailOtpIdpBaseEndpoint` |
| `client.jwtRefresh` | `JwtRefreshEndpoint` | `samanvaya_server/lib/src/auth/jwt_refresh_endpoint.dart` | Built-in Auth Core | Inherited from `RefreshJwtTokensEndpoint` |
| `client.modules.serverpod_auth_core.userProfileInfo` | Built-in module | `serverpod_auth_idp_server` | Authenticated | `get()` (returns `UserProfileModel`) |

Existing DTO: `Greeting` (`samanvaya_server/lib/src/greetings/greeting.spy.yaml`).

---

## 3. Member 1 Contracts — Backend & Integration (`integration`)

### 3.1 Built-in User Profile Retrieval & Editing (Serverpod RPC — Reuse Auth Core)
- **Kind:** Serverpod RPC (existing `serverpod_auth_core` module)
- **Owner:** Member 1 | **Consumers:** Member 4 (`AccessibilityProfileService`), app shell header/account menu
- **Retrieval (existing):** `client.modules.serverpod_auth_core.userProfileInfo.get()`
- **Editing (optional Stage 5 addition):** Expose `class UserProfileEditEndpoint extends UserProfileEditBaseEndpoint {}` in `samanvaya_server/lib/src/auth/` to reuse Serverpod's built-in profile editing instead of creating a custom profile table.
- **Validation / errors:** Handled by `serverpod_auth_core`; returns auth error when unauthenticated.
- **Offline behavior:** Display cached profile name/email (or "Guest") when offline.
- **Mock:** `MockAccessibilityProfileService` returns a guest or sample local profile.
- **Serverpod-backed adapter (Stage 5.5):** `ServerpodAccessibilityProfileService` (`samanvaya_flutter/lib/core/services/serverpod_accessibility_profile_service.dart`) returns `UserDisplayProfile.guest` when signed out, fetches `client.modules.serverpod_auth_core.userProfileInfo.get()` when signed in, caches only non-sensitive display metadata per `authUserId`, keeps `canEditProfile() == false`, and rethrows on fetch error if no cache exists for that user (never silently substitutes mock or guest data).

### 3.2 `UserPreferencesEndpoint` (Serverpod RPC — **Implemented**)
- **Status:** Implemented & verified with DB-backed integration tests (Stage 5.4)
- **Kind:** Serverpod RPC (`samanvaya_server/lib/src/preferences/user_preferences_endpoint.dart`)
- **Owner:** Member 1 | **Consumers:** `PreferencesService` (shared across Members 2, 3, 4)
- **Auth:** `requireLogin => true`; `authUserId` always derived from `session.authenticated?.authUserId`.
- **Methods:**
  ```dart
  Future<UserPreferences> getMyPreferences(Session session)
  Future<UserPreferencesSaveResult> saveMyPreferences(
    Session session,
    UserPreferencesInput input,
    int? expectedVersion,
  )
  Future<UserPreferencesSaveResult> resetMyPreferences(
    Session session,
    int? expectedVersion,
  )
  ```
- **Input / Output / Exception models (`.spy.yaml` DTOs, no schema change):**
  - `UserPreferencesInput`: `preferredLanguage`, `voiceLocale?`, `textScale`, `highContrast`, `reduceMotion`, `sensoryFriendlyMode`, `simplifiedLayout`, `captionsEnabled`, `audioAlertsEnabled`, `hapticAlertsEnabled`, `visualAlertsEnabled`.
  - `UserPreferencesSaveResult`: `conflict: bool`, `preferences: UserPreferences` (saved row on success; latest server row on conflict).
  - `UserPreferencesValidationException(field, message)` (distinct name to avoid colliding with Flutter's `PreferencesValidationException`).
- **Concurrency:** `getMyPreferences` uses atomic `INSERT ... ON CONFLICT ("authUserId") DO NOTHING` inside a transaction to initialize defaults at `version = 1`. `saveMyPreferences` uses `LockMode.forUpdate`; matching `expectedVersion` increments `version + 1`, while stale/null versions against an existing row (or concurrent first-time insert race) return `conflict: true` with the latest server row without overwriting.
- **Validation:** BCP-47 tags (max 16 chars; blank `voiceLocale` normalized to `null`), `textScale` finite in `[0.8, 2.0]` (non-finite doubles also rejected by JSON serialization).
- **Permissions / offline:** No device permissions. Offline calls continue using `PreferencesService` local state.
- **Mock:** In-memory `MockPreferencesService`.
- **Serverpod-backed adapter (Stage 5.5):** `ServerpodPreferencesService` (`samanvaya_flutter/lib/core/services/serverpod_preferences_service.dart`) connects to `getMyPreferences`, `saveMyPreferences`, and `resetMyPreferences` via `UserPreferencesGateway`, caches per user (`samanvaya.prefs.user.<authUserId>.v1`) vs guest (`samanvaya.prefs.guest.v1`) via `LocalKeyValueStore` (`SharedPreferencesAsync`), keeps guest preferences **strictly separate** from authenticated accounts (never auto-transfers guest edits on sign-in), preserves `isDirty` across network errors, conflicts, and newer local edits made while a sync/reset request is in flight (`_editRevision`), discards stale async responses after auth switches (`_sessionEpoch`), supports `resolveConflict(keepLocal: ...)`, and maps `UserPreferencesValidationException` to `PreferencesValidationException`.

### 3.3 `QuickPhraseEndpoint` (Serverpod RPC — **Implemented**)
- **Status:** Implemented & verified with DB-backed integration tests (Stage 5.4)
- **Kind:** Serverpod RPC (`samanvaya_server/lib/src/quick_phrases/quick_phrase_endpoint.dart`)
- **Owner:** Member 1 | **Consumers:** Member 4 (`QuickPhraseService`)
- **Auth:** `requireLogin => true`; strictly scoped to `session.authenticated?.authUserId`.
- **Methods:**
  ```dart
  Future<List<QuickPhrase>> listMyPhrases(Session session, {String? category})
  Future<QuickPhrase> createPhrase(Session session, QuickPhraseInput input)
  Future<QuickPhrase> updatePhrase(Session session, int id, QuickPhraseInput input)
  Future<void> deletePhrase(Session session, int id)
  ```
- **Input / Output / Exception models (`.spy.yaml` DTOs, no schema change):**
  - `QuickPhraseInput`: `label` (`1..60`), `phraseText` (`1..300`), `category` (`1..32`, default `'general'`), `locale` (BCP-47 max 16, default `'en'`), `sortOrder` (`>= 0`), `isFavorite` (`bool`).
  - `QuickPhrase`: includes server-assigned `id`, `authUserId`, `createdAt`, `updatedAt`.
  - Exceptions: `QuickPhraseApiValidationException(field, message)`, `QuickPhraseApiNotFoundException(id)`, `QuickPhraseApiLimitException(maxCount)` (distinct names to avoid colliding with Flutter's `QuickPhrase*Exception`).
- **Ordering:** `isFavorite DESC`, `sortOrder ASC`, `id ASC`.
- **Validation / concurrency:** Enforces lengths, category slug, BCP-47 locale, `sortOrder >= 0`, ownership on update/delete (throws `QuickPhraseApiNotFoundException` without revealing cross-user existence), and a **concurrency-safe 100-phrase cap** serialized per user via `pg_advisory_xact_lock(hashtextextended(@lockKey, 0))`.
- **Mock:** In-memory `MockQuickPhraseService`.
- **Serverpod-backed adapter (Stage 5.5):** `ServerpodQuickPhraseService` (`samanvaya_flutter/lib/core/services/serverpod_quick_phrase_service.dart`) connects to `listMyPhrases`, `createPhrase`, `updatePhrase`, and `deletePhrase` via `QuickPhraseGateway`, enforces canonical ordering and category merging, caches per user (`samanvaya.quick_phrases.user.<authUserId>.v1`) vs guest (`samanvaya.quick_phrases.guest.v1`), maps `QuickPhraseApi*Exception` to `QuickPhrase*Exception`, marks `isSynced: true` only after server confirmation, discards stale async responses across auth switches (`_sessionEpoch`), and rethrows network errors without falsely reporting sync success or queuing offline mutations.

### 3.4 Shared `PreferencesService` & DI Contract (Implemented — Local Dart Interface)
- **Kind:** Local Dart interface (`samanvaya_flutter/lib/core/services/preferences_service.dart`)
- **Owner:** Member 1 | **Consumers:** Member 4 (editor UI & theme), Member 2 (alert/TTS flags), Member 3 (caption/TTS flags)
- **Implemented Dart interface:**
  ```dart
  abstract interface class PreferencesService {
    ValueListenable<PreferencesState> get state;
    Future<void> load();
    Future<void> update(UserPreferencesDraft draft);
    Future<void> resolveConflict({required bool keepLocal});
    Future<void> resetToDefaults();
    Future<void> syncWithServer();
    bool wouldDisableAllAlerts(UserPreferencesDraft draft);
    void dispose();
  }
  ```
- **Models:** `UserPreferencesDraft` (editable fields), `UserPreferencesSnapshot` (temporary client snapshot until Stage 5 generated `UserPreferences` model lands), `PreferencesState` (`current`, `baseServerVersion?`, `isDirty`, `isSyncing`, `conflictServerCopy?`, `errorMessage?`), `PreferencesValidation`, `PreferencesValidationException`.
- **Validation / errors:** Clamps/validates locally before writing cache; preserves `isDirty = true` on network error; exposes `conflictServerCopy` without dropping local edits.
- **Lifecycle:** Always call `dispose()` (or `AppDependencies.dispose()`) during teardown/tests to release `ValueNotifier` resources.
- **Permissions / offline:** None. 100% offline-first.
- **Mock (implemented):** `MockPreferencesService` is **in-memory only** (does not persist across restarts) and exposes `simulateOffline` and `simulateRemoteServerUpdate(...)` for tests.
- **DI & shell contract (implemented):**
  - `AppConfig` (`lib/core/config/app_config.dart`) — defaults `useMockServices: true`, `defaultLocale: 'en'`.
  - `AppDependencies` (`lib/core/config/app_dependencies.dart`) — holds `preferencesService`, `quickPhraseService`, `accessibilityProfileService`, `isMockMode`, `AppDependencies.mock(...)`, `AppDependencies.serverpod(...)`, `initializeForBootstrap({config, serverpodClient, keyValueStore})`, and `dispose()`. When `useMockServices: false`, requires an initialized Serverpod `Client` (passed in or initialized via `initializeClient()` in `lib/client.dart`) and wires real Serverpod-backed adapters without silently falling back to mocks.
  - `LocalKeyValueStore` (`lib/core/services/local_key_value_store.dart`) — `SharedPreferencesKeyValueStore` (`SharedPreferencesAsync`) and `InMemoryKeyValueStore` for deterministic tests. Never stores passwords, auth tokens, or precise location history.
  - `AppShellBuilder` & `AppDependenciesScope` (`lib/core/services/app_shell_contract.dart`) — bootstrap integration contract for Member 4's application shell.

> Note: `QuickPhraseService` (`lib/core/services/quick_phrase_service.dart`, with `dispose()`) and `AccessibilityProfileService` (`lib/core/services/accessibility_profile_service.dart`) are also implemented with in-memory mocks (`MockQuickPhraseService`, `MockAccessibilityProfileService`).

### 3.5 Shared `SpeechCoordinator` (Stage 5.5.1 — Local Dart Interface)
- **Kind:** Local Dart interface (`samanvaya_flutter/lib/core/services/speech_coordinator.dart`)
- **Owner:** Member 1 | **Consumers:** Member 2 (`blindAssistance`), Member 3 (`signCommunication`), Member 4 (`aacCommunication`, `environmental`)
- **Implementations:**
  - `FlutterTtsSpeechCoordinator` (`lib/core/services/flutter_tts_speech_coordinator.dart`) — single shared lazily initialized `FlutterTts` engine serialized via an internal async queue (`awaitSpeakCompletion(false)` to prevent stop deadlocks), module-switch automatic-announcement gating (`skippedInactiveModule`), stale-callback immunity during preemption/stop/setup/dispose, ephemeral non-logged `activeText`, and graceful platform/locale failures. *(Upstream limitation: `flutter_tts 4.2.5` callbacks carry no utterance ID, so a severely delayed native callback arriving after a replacement `engine.speak()` starts cannot be distinguished from the replacement utterance in Dart.)*
  - `MockSpeechCoordinator` (`lib/core/services/mock_speech_coordinator.dart`) — deterministic in-memory mock mirroring priority, preemption, ownership, module-switch gating, and unavailable rules.
- **Exact contract:**
  ```dart
  enum SpeechOwner { blindAssistance, signCommunication, aacCommunication, environmental, system }
  enum SpeechPriority { automatic, explicit }
  enum SpeechOutcome { completed, skippedBusy, skippedInactiveModule, skippedEmpty, cancelled, unavailable }

  abstract interface class SpeechCoordinator {
    ValueListenable<SpeechPlaybackState> get state;
    Future<SpeechOutcome> speak(SpeechRequest request);
    Future<void> stopForOwner(SpeechOwner owner);
    Future<void> stopAll();
    Future<void> onActiveModuleChanged(SpeechOwner? activeOwner);
    void dispose();
  }
  ```
- **Priority & alert rules:**
  - `explicit` speech (AAC quick phrases, typed speech, user "Read aloud") preempts active `automatic` speech and earlier `explicit` speech, and is **never** gated by `audioAlertsEnabled`.
  - `automatic` announcements **never** interrupt active `explicit` speech (`SpeechOutcome.skippedBusy`); callers check `PreferencesService.state.value.current.audioAlertsEnabled` before submitting `automatic` requests.
  - `automatic` speech preempts another `automatic` utterance only when `interrupt: true`.
- **Lifecycle:** Exposed via `AppDependencies.speechCoordinator` (optional on base `const AppDependencies(...)` for compatibility; always populated by `mock()`, `serverpod()`, and `initializeForBootstrap()`). Always disposed by `AppDependencies.dispose()`.

---

## 4. Common Feature State Convention

All local feature controllers expose four explicit states:
- `loading` — initializing hardware, models, assets, or providers.
- `success` — producing valid live or mocked output.
- `error` — recoverable failure (permission denied, sensor error, network timeout) with retry action.
- `unavailable` — unsupported platform/hardware/vocabulary item with accessible fallback.

---

## 5. Member 2 Contracts — Blind & Visual Assistance (`feature/member-2`)

**Owned folder:** `samanvaya_flutter/lib/features/blind_assistance/` (with `assets/blind_assistance/` and `test/features/blind_assistance/`).

**Entry screen:** `BlindAssistanceScreen` | **Route:** `/blind-assistance` | **Serverpod RPCs:** None required for MVP.

### 5.1 `CameraService`
- **Owner:** Member 2 | **Consumers:** Member 2 (`ObjectDetectionService`, `OcrService`) | **Kind:** Local Dart interface
- **Interface:**
  ```dart
  abstract interface class CameraService {
    ValueListenable<CameraStatus> get status;
    Future<void> initialize();
    Stream<CameraFrame> get frameStream;
    Future<CameraFrame> captureSnapshot();
    Future<void> dispose();
  }
  ```
- **Models:** `CameraStatus` (`uninitialized`, `loading`, `ready`, `permissionDenied`, `unavailable`, `error`), `CameraFrame` (ephemeral in-memory bytes/metadata — never saved to disk or DB).
- **Validation / errors:** Handles denied/permanently-denied permission and missing camera hardware gracefully.
- **Permissions:** Camera (`CAMERA` + `NSCameraUsageDescription`, managed by Member 1). **Plugin:** `camera: 0.12.2` (shared with Member 3).
- **Offline:** 100% offline. **Mock:** `MockCameraService` producing synthetic frames.

### 5.2 `ObjectDetectionService`
- **Owner:** Member 2 | **Consumers:** Member 2 | **Kind:** Local Dart interface (on-device AI)
- **Interface:**
  ```dart
  abstract interface class ObjectDetectionService {
    Future<void> initialize();
    Future<DetectionResult> analyzeFrame(CameraFrame frame);
    Future<void> dispose();
  }
  ```
- **Models:** `DetectedItem` (`label: String`, `category: DetectedCategory` [object, person, obstacle], `confidence: double`, `relativePosition: RelativePosition` [left, center, right], `proximityHint: ProximityLevel` [near, medium, far, unknown]), `DetectionResult` (`items: List<DetectedItem>`, `timestamp: DateTime`, `isApproximate: bool`).
- **Validation / errors:** Filters detections below confidence threshold (e.g., `0.45`); surfaces `unavailable` if on-device model cannot load.
- **Plugin:** `tflite_flutter: 0.12.1` (selected over `google_mlkit_object_detection` for explicit `"person"` & COCO obstacle labels; Apache-2.0). Requires a verified `.tflite` model + `labels.txt` in `assets/blind_assistance/` before declaring assets in `pubspec.yaml`.
- **Permissions:** Uses `CameraService` frames. **Offline:** 100% offline (mobile + desktop; mock/unavailable on web). **Mock:** `MockObjectDetectionService` emitting sample chair/person detections.
- **MVP note:** Approximate obstacle awareness & person detection only — no safety-critical navigation guarantees.

### 5.3 `OcrService`
- **Owner:** Member 2 | **Consumers:** Member 2 | **Kind:** Local Dart interface (on-device OCR)
- **Interface:**
  ```dart
  abstract interface class OcrService {
    Future<void> initialize();
    Future<OcrResult> recognizeText(CameraFrame frame, {String? languageHint});
    Future<void> dispose();
  }
  ```
- **Models:** `OcrBlock` (`text: String`, `confidence: double?`), `OcrResult` (`fullText: String`, `blocks: List<OcrBlock>`, `timestamp: DateTime`).
- **Validation / errors:** Trims blank text; returns empty `OcrResult` when no text is detected; catches OCR engine errors without crashing camera preview.
- **Plugin:** `google_mlkit_text_recognition: 1.0.3` (Android `21+`, iOS `15.0+`; mock/unavailable on web/desktop).
- **Permissions:** Uses `CameraService`. **Offline:** On-device OCR preferred. **Mock:** `MockOcrService` returning sample signboard/document text.
- **Privacy:** OCR captures remain ephemeral in memory; never persisted by default.

### 5.4 `AnnouncementService` (TTS)
- **Owner:** Member 2 | **Consumers:** Member 2 | **Kind:** Local Dart interface
- **Interface:**
  ```dart
  abstract interface class AnnouncementService {
    Future<void> speak(String text, {bool interrupt = false, String? locale});
    Future<void> stop();
  }
  ```
- **Models:** Input `String` + priority flag; respects `PreferencesService.audioAlertsEnabled` and `voiceLocale ?? preferredLanguage`.
- **Validation / errors:** Ignores empty strings; throttles repeated identical announcements; degrades cleanly when TTS voice unavailable.
- **Permissions:** None (audio output). **Offline:** Yes (using platform TTS voices). **Mock:** `MockAnnouncementService` recording spoken queue.
- **Integration dep:** Shares installed `flutter_tts: 4.2.5` plugin with Member 3 (`CommunicationTtsService`). Stop active speech on screen exit.

### 5.5 `ProximityAlertFeedbackService` & `HapticFeedbackInterface`
- **Owner:** Member 2 | **Consumers:** Member 2 (Haptic interface optionally promoted to `core/` if shared) | **Kind:** Local Dart interface
- **Interfaces:**
  ```dart
  abstract interface class HapticFeedbackService {
    Future<void> trigger(HapticPattern pattern); // light, warning, urgent
  }

  abstract interface class ProximityAlertFeedbackService {
    Future<void> notify(DetectedItem item); // combines TTS + haptic per PreferencesService
  }
  ```
- **Validation / errors:** Respects `audioAlertsEnabled`, `hapticAlertsEnabled`, `visualAlertsEnabled`, and `sensoryFriendlyMode` (gentler cadence); no-op safely on devices without vibrator.
- **Permissions:** Vibration permission on Android (Member 1 manages). **Offline:** 100% offline. **Mock:** `MockHapticFeedbackService` + `MockProximityAlertFeedbackService`.

---

## 6. Member 3 Contracts — Deaf & Sign Communication (`feature/member-3`)

**Owned folders:** `samanvaya_flutter/lib/features/sign_communication/`, `assets/avatar/`, `assets/sign_animations/` (with `test/features/sign_communication/`).

**Entry screen:** `SignCommunicationScreen` | **Route:** `/sign-communication` | **Serverpod RPCs:** None required for MVP.

**Exclusive ownership:** Member 3 exclusively owns the virtual 3D human avatar, sign animations, sign recognition, and text-to-sign implementation.

### 6.1 `SpeechToTextService`
- **Owner:** Member 3 | **Consumers:** Member 3 (live captions & optional speech-to-sign input) | **Kind:** Local Dart interface
- **Interface:**
  ```dart
  abstract interface class SpeechToTextService {
    ValueListenable<bool> get isListening;
    Future<void> initialize({String? locale});
    Stream<CaptionSegment> startListening({String? locale});
    Future<void> stopListening();
  }
  ```
- **Models:** `CaptionSegment` (`text: String`, `isFinal: bool`, `locale: String`, `timestamp: DateTime`).
- **Validation / errors:** Handles mic permission denial, recognizer busy, and unsupported locale with `error`/`unavailable`.
- **Permissions:** Microphone (Member 1 manages).
- **Offline:** On-device STT where supported; surfaces clear offline status if platform engine needs network.
- **Privacy:** Ephemeral memory only — **do not persist audio recordings or transcripts by default.**
- **Mock:** `MockSpeechToTextService` streaming sample English caption segments.

### 6.2 `CommunicationTtsService`
- **Owner:** Member 3 | **Consumers:** Member 3 (sign-to-speech & typed communication output) | **Kind:** Local Dart interface
- **Interface:**
  ```dart
  abstract interface class CommunicationTtsService {
    Future<void> speak(String text, {String? locale});
    Future<void> stop();
  }
  ```
- **Validation / errors:** Skips blank strings; respects `voiceLocale ?? preferredLanguage`; handles missing TTS voice gracefully.
- **Permissions:** None. **Offline:** Yes (platform TTS). **Mock:** `MockCommunicationTtsService`.
- **Integration dep:** Shares installed `flutter_tts: 4.2.5` plugin with Member 2. Stop active speech on screen exit.

### 6.3 `SignRecognitionService`
- **Owner:** Member 3 | **Consumers:** Member 3 | **Kind:** Local Dart interface (on-device gesture AI)
- **Interface:**
  ```dart
  abstract interface class SignRecognitionService {
    List<String> get supportedGestures;
    Future<void> initialize();
    Stream<SignRecognitionResult> startRecognition();
    Future<void> stopRecognition();
    Future<void> dispose();
  }
  ```
- **Models:** `SignRecognitionResult` (`gloss: String`, `text: String`, `confidence: double`, `isSupported: bool`, `timestamp: DateTime`).
- **Validation / errors:** Filters low-confidence predictions; marks unknown gestures `isSupported: false` rather than fabricating translations.
- **Permissions:** Camera (Member 1 manages). **Offline:** 100% on-device target. **Mock:** `MockSignRecognitionService` emitting a small supported gesture sequence.
- **Honest MVP scope:** Limited predefined gesture vocabulary only — **not** full sign-language recognition or grammar translation.

### 6.4 `TextToSignService`
- **Owner:** Member 3 | **Consumers:** Member 3 (optional read-only consumer: Member 4 AAC phrases if requested later) | **Kind:** Local Dart interface
- **Interface:**
  ```dart
  abstract interface class TextToSignService {
    List<String> get supportedVocabulary;
    SignSequenceResult convert(String text, {String? locale});
  }
  ```
- **Models:** `SignToken` (`gloss: String`, `assetPath: String?`, `durationMs: int`, `isSupported: bool`), `SignSequenceResult` (`sourceText: String`, `tokens: List<SignToken>`, `unsupportedWords: List<String>`).
- **Validation / errors:** Trims/normalizes punctuation and case; unsupported words return `isSupported: false` with fallback metadata (never silently dropped).
- **Permissions / offline:** None. 100% offline bundled dictionary lookup. **Mock:** `MockTextToSignService` with starter English vocabulary.

### 6.5 `SignAvatarService` & `SignAvatarViewContract`
- **Owner:** Member 3 (exclusive) | **Consumers:** Member 3 (and any approved future caller via public contract only) | **Kind:** Local Dart interface & widget contract
- **Interface:**
  ```dart
  abstract interface class SignAvatarService {
    List<String> get supportedVocabulary;
    ValueListenable<SignAvatarPlaybackState> get playbackState;
    Future<void> preloadAssets();
    Future<void> playSequence(List<SignToken> tokens);
    Future<void> pause();
    Future<void> resume();
    Future<void> stop();
    Future<void> dispose();
  }
  ```
- **Widget contract (`SignAvatarViewContract`):** Embeddable widget accepting `SignAvatarService`, `reduceMotion`, `highContrast`, and optional `onUnsupportedToken` callback; renders 3D avatar playback from `assets/avatar/` & `assets/sign_animations/` OR an accessible text/gloss fallback card when a token is unsupported or WebGL/3D is unavailable.
- **Models:** `SignAvatarPlaybackState` (`status`: `idle`, `loading`, `playing`, `paused`, `completed`, `unsupportedFallback`, `error`; `activeToken: SignToken?`; `progress: double`).
- **Validation / errors:** Gracefully skips/falls back on missing animation files; respects `reduceMotion` and `sensoryFriendlyMode`.
- **Permissions / offline:** None. 100% offline with bundled assets (`assets/avatar/` and `assets/sign_animations/` pending real licensed files; not declared in `pubspec.yaml` yet). **Mock:** `MockSignAvatarService` simulating playback timeline and unsupported-sign fallback.
- **Installed packages (Stage 5.3.2):** `web: 1.1.1` (direct `>=1.1.0 <1.1.2`, Web `HtmlElementView`/JS bridge) and `webview_flutter: 4.13.1` (direct `>=4.10.0 <4.14.0`, Android/iOS/macOS WebView bridge). Note: `pubspec.lock` currently resolves transitive `webview_flutter_wkwebview: 3.27.2` (`sdk: ^3.13.0`, `flutter: >=3.47.0`) on local Flutter `3.50.3`. See [docs/integration_guide.md](./integration_guide.md) for security, offline bundling, fallback, and separate licensing rules (Three.js MIT; avatar models & ISL animations pending verification).

### 6.6 Pending Scope Confirmation: Environmental Sound Recognition
- **Status:** **PENDING SCOPE CONFIRMATION** (removed from active Member 3 commitments).
- Previous Stage 4.3 docs placed environmental sound recognition (alarms, horns, doorbells) under Member 3, but it is **not explicitly assigned** in the official Stage 4.4 hybrid work division. Do not implement or add dependencies for it until the team explicitly confirms whether it is assigned to an owner or deferred post-MVP.

---

## 7. Member 4 Contracts — Environmental & Accessibility (`feature/member-4`)

**Owned folders:** `samanvaya_flutter/lib/features/environmental/`, `samanvaya_flutter/lib/features/accessibility/`, `samanvaya_flutter/lib/navigation/`, shared app UI & theme (with namespaced assets & tests).

**Entry screens & routes:**
- `EnvironmentalScreen` | `/environmental`
- `AccessibilityHomeScreen` | `/accessibility`
- `AccessibilityProfileScreen` | `/accessibility/preferences`
- `QuickPhrasesBoardScreen` | `/accessibility/aac`
- `VisualScheduleScreen` | `/accessibility/schedules`

### 7.1 `LocationService`
- **Owner:** Member 4 | **Consumers:** Member 4 (`WeatherService`, `EnvironmentalAlertService`) | **Kind:** Local Dart interface
- **Interface:**
  ```dart
  abstract interface class LocationService {
    Future<LocationSnapshot?> getCurrentLocation();
    Future<LocationPermissionState> checkPermission();
  }
  ```
- **Models:** `LocationSnapshot` (`latitude: double`, `longitude: double`, `accuracyMeters: double?`, `capturedAt: DateTime`), `LocationPermissionState` (`granted`, `denied`, `deniedForever`, `serviceDisabled`, `unavailable`).
- **Validation / errors:** Handles disabled GPS, timeout, and denied permission without blocking other tabs.
- **Permissions:** Foreground location only (`ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `NSLocationWhenInUseUsageDescription`; managed by Member 1; **no background tracking**). **Plugin:** `geolocator: 14.2.0` (MIT). **Offline:** Returns last ephemeral in-memory reading or `null` — **do not persist precise location history by default.**
- **Mock:** `MockLocationService` returning configurable sample coordinates.

### 7.2 `WeatherService`
- **Owner:** Member 4 | **Consumers:** Member 4 (`EnvironmentalScreen`, `EnvironmentalAlertService`) | **Kind:** External Provider API adapter (behind local Dart interface)
- **Interface:**
  ```dart
  abstract interface class WeatherService {
    Future<WeatherReport> fetchWeather(LocationSnapshot location);
  }
  ```
- **Models:** `WeatherReport` (`temperatureC: double`, `conditionCode: String`, `summary: String`, `humidityPercent: int?`, `windSpeedKph: double?`, `observedAt: DateTime`, `isStale: bool`).
- **Validation / errors:** Enforces request timeout (e.g., 8s), validates numeric ranges, falls back to last short-lived in-memory report marked `isStale: true`, or returns `error`/`unavailable`.
- **Plugin & provider (Stage 5.3.3):** `http: 1.7.0` (direct `^1.6.0`, BSD-3-Clause). Recommended free non-commercial provider: **Open-Meteo** (no API key, CC BY 4.0 attribution required in UI, 600/min · 5,000/hr · 10,000/day free limits).
- **Secrets rule:** Never commit API keys to Git; use an unauthenticated public endpoint for MVP (Open-Meteo free tier) or runtime `--dart-define`.
- **Permissions / offline:** Uses `LocationSnapshot`; shows clear offline fallback. **Mock:** `MockWeatherService` returning sample conditions & extreme-weather test states.

### 7.3 `EnvironmentalAlertService`
- **Owner:** Member 4 | **Consumers:** Member 4 | **Kind:** Local Dart interface
- **Interface:**
  ```dart
  abstract interface class EnvironmentalAlertService {
    List<EnvironmentalAlert> evaluate(WeatherReport report, {MotionSnapshot? motion});
  }
  ```
- **Models:** `EnvironmentalAlert` (`id: String`, `severity` [info, advisory, warning], `title: String`, `message: String`, `timestamp: DateTime`).
- **Validation / errors:** Deterministic threshold rules (e.g., extreme heat, heavy rain/storm advisories); respects `PreferencesService` alert toggles and `sensoryFriendlyMode`.
- **Permissions / offline:** Pure computation on cached/mock reports (100% offline-safe). **Mock:** Supplied via `MockWeatherService` advisory scenarios.

### 7.4 `MotionSensorService` *(Optional — If Useful)*
- **Owner:** Member 4 | **Consumers:** Member 4 | **Kind:** Local Dart interface
- **Interface:**
  ```dart
  abstract interface class MotionSensorService {
    Future<bool> isAvailable();
    Stream<MotionSnapshot> watchMotion();
  }
  ```
- **Models:** `MotionSnapshot` (`accelMagnitude: double`, `isMoving: bool`, `timestamp: DateTime`).
- **Plugin (optional):** `sensors_plus: 7.1.1` (BSD-3-Clause).
- **Permissions / offline:** Platform motion sensor check; gracefully returns `unavailable` on web/emulators without sensors. **Mock:** `MockMotionSensorService`.

### 7.5 `AccessibilityProfileService`
- **Owner:** Member 4 | **Consumers:** Member 4 (profile & preferences screens) | **Kind:** Local Dart facade over Member 1's Serverpod Auth Core + `PreferencesService`
- **Interface:**
  ```dart
  abstract interface class AccessibilityProfileService {
    Future<UserDisplayProfile> getProfile();
    Future<bool> canEditProfile();
  }
  ```
- **Models:** `UserDisplayProfile` (`displayName: String`, `email: String?`, `isGuest: bool`, `avatarUrl: String?`).
- **Behavior:** Reads `client.modules.serverpod_auth_core.userProfileInfo.get()` when signed in; returns `"Guest"` when signed out/offline. Pairs directly with Member 1's `PreferencesService` for editable settings.
- **Mock:** `MockAccessibilityProfileService`.

### 7.6 `PreferencesService` Consumption
- **Owner:** Member 1 (contract & impl) | **Consumer:** Member 4 (screens, theme builder, `SensoryModeService`)
- Member 4 binds the shared theme (`highContrast`, `textScale`, `reduceMotion`, `sensoryFriendlyMode`, `simplifiedLayout`) and preference editor UI strictly to `PreferencesService` — showing a confirmation warning before disabling all three alert channels.

### 7.7 `QuickPhraseService` (AAC Communication Board)
- **Owner:** Member 4 (local interface & UI) | **Backend owner:** Member 1 (`QuickPhraseEndpoint`) | **Kind:** Local Dart interface wrapping Serverpod RPC when signed in
- **Interface:**
  ```dart
  abstract interface class QuickPhraseService {
    ValueListenable<List<QuickPhraseItem>> get phrases;
    Future<void> load({String? category});
    Future<QuickPhraseItem> add(QuickPhraseDraft draft);
    Future<QuickPhraseItem> update(int id, QuickPhraseDraft draft);
    Future<void> remove(int id);
    void dispose();
  }
  ```
- **Models:** `QuickPhraseItem` (`id: int`, `label`, `phraseText`, `category`, `locale`, `sortOrder`, `isFavorite`, `isSynced: bool`), `QuickPhraseDraft`.
- **Validation / errors:** Mirrors server rules (`label` 1–60 chars, `phraseText` 1–300 chars, cap `100` phrases); handles offline edits gracefully and reports sync failures without losing data.
- **Offline / guest:** Loads built-in English starter phrases locally; persists guest phrases on-device.
- **Mock:** `MockQuickPhraseService` with pre-populated AAC phrases.

### 7.8 `VisualScheduleService` (Local-First)
- **Owner:** Member 4 | **Consumers:** Member 4 | **Kind:** Local Dart interface (local-first — **no Serverpod table in MVP**)
- **Interface:**
  ```dart
  abstract interface class VisualScheduleService {
    ValueListenable<List<ScheduleEntry>> get entries;
    Future<void> load();
    Future<void> save(ScheduleEntry entry);
    Future<void> toggleCompleted(String id);
    Future<void> remove(String id);
  }
  ```
- **Models:** `ScheduleEntry` (`id: String`, `title: String`, `timeLabel: String`, `iconKey: String`, `notes: String?`, `isCompleted: bool`, `sortOrder: int`).
- **Validation / errors:** Non-empty title (max 80 chars); handles corrupt local cache by resetting safely to empty/starter sample.
- **Plugin (Stage 5.3.3):** `shared_preferences: 2.5.6` (BSD-3-Clause; prefer `SharedPreferencesAsync` or `SharedPreferencesWithCache` for new persistence adapters).
- **Permissions / offline:** 100% local-first offline. **Mock:** `MockVisualScheduleService` with starter daily routine items.

### 7.9 `SensoryModeService`
- **Owner:** Member 4 | **Consumers:** Member 4 (shared app shell, theme, and optional read by Members 2 & 3) | **Kind:** Local Dart interface backed by `PreferencesService`
- **Interface:**
  ```dart
  abstract interface class SensoryModeService {
    ValueListenable<SensoryProfile> get activeProfile;
    Future<void> setSensoryFriendlyMode(bool enabled);
    Future<void> setSimplifiedLayout(bool enabled);
    Future<void> setReduceMotion(bool enabled);
    Future<void> setHighContrast(bool enabled);
  }
  ```
- **Models:** `SensoryProfile` (`sensoryFriendlyMode`, `simplifiedLayout`, `reduceMotion`, `highContrast`, `textScale`).
- **Validation / errors:** Delegates persistence & conflict handling to `PreferencesService`.
- **Permissions / offline:** None. 100% offline-safe. **Mock:** Backed by `MockPreferencesService`.

## 8. Integration Dependency Summary

| Service | Depends On |
| --- | --- |
| `PreferencesService` | `UserPreferencesEndpoint` (when online/signed in) + local cache (`shared_preferences` evaluated) |
| `QuickPhraseService` | `QuickPhraseEndpoint` (when online/signed in) + local cache |
| `AccessibilityProfileService` | Built-in `serverpod_auth_core.userProfileInfo` + `PreferencesService` |
| `SensoryModeService` | `PreferencesService` |
| `ObjectDetectionService`, `OcrService` | `CameraService` |
| `ProximityAlertFeedbackService` | `AnnouncementService`, `HapticFeedbackService`, `PreferencesService` |
| `SignAvatarService` | Bundled `assets/avatar/` & `assets/sign_animations/` + `PreferencesService` (`reduceMotion`, `sensoryFriendlyMode`) |
| `WeatherService`, `EnvironmentalAlertService` | `LocationService`, optional `MotionSensorService`, `PreferencesService` |
| `RoutingService` | `RoutingEndpoint` (Serverpod, authenticated) + `openRouteServiceApiKey` server secret |
| `DestinationSearchService` | Replaceable geocoder (`NominatimDestinationSearchService` explicit-submit only, or mock) |

## 9. Interactive GPS Routing & Destination Search Contracts (Completed)

> **Non-certification notice:** Wheelchair-oriented routes are best-effort OpenStreetMap guidance via HeiGIT OpenRouteService. They are **not** certified accessible or guaranteed obstacle-free. UIs must display `accessibilityNotice` verbatim whenever `mode == RoutingMode.wheelchair`, plus the assistive-guidance safety disclaimer (not a replacement for mobility aids or professional assistance).

### 9.1 Serverpod `RoutingEndpoint` (`samanvaya_server/lib/src/routing/`)

- **Upstream URL:** `https://api.heigit.org/openrouteservice/v2/directions/{profile}/geojson` (`foot-walking`, `wheelchair`). *(Migrated from deprecated `api.openrouteservice.org`.)*
- **Auth:** `requireLogin => true` (guest requests rejected with `ServerpodUnauthenticatedException`).
- **Database tables / migrations:** **None.** All DTOs are non-table `.spy.yaml` models; coordinates, destinations, and route history are never persisted.
- **Managed server secret:** `openRouteServiceApiKey` (`session.passwords['openRouteServiceApiKey']` / `SERVERPOD_PASSWORD_openRouteServiceApiKey` env var). Sent exclusively via the HTTP `Authorization` header (never query strings, Flutter assets, `--dart-define`, logs, or Git).
- **Method:** `Future<RouteResponse> computeRoute(RouteRequest request)`
- **Models:**
  - `RoutingProfile`: `walking`, `wheelchair`
  - `RoutePoint`: `latitude` (`double`), `longitude` (`double`)
  - `RouteRequest`: `origin` (`RoutePoint`), `destination` (`RoutePoint`), `profile` (`RoutingProfile`), `language` (`String`, default `'en'`)
  - `RouteStep`: `instruction` (`String`), `distanceMeters` (`double`), `durationSeconds` (`double`), `maneuverType` (`int?`), `startWayPointIndex` (`int?`), `endWayPointIndex` (`int?`), `streetName` (`String?`), `exitNumber` (`int?`). Gateway validates `0 <= start <= end < geometry.length` and monotonic ordering (`start >= lastEndIndex`); malformed indices remain `null`.
  - `RouteResponse`: `profile`, `distanceMeters`, `durationSeconds`, `geometry` (`List<RoutePoint>`), `steps` (`List<RouteStep>`), `provider` (`'openrouteservice'`), `attribution`, `accessibilityNotice` (`String?`)
- **Serializable exceptions:**
  - `RoutingValidationException(field, message)` — invalid/NaN/out-of-bounds coordinates, `< 5 m` identical points, `> 50 km` straight-line distance, or invalid BCP-47 language tag.
  - `RoutingRateLimitException(retryAfterSeconds, message)` — per-user sliding window (`10/min`, `100/hr`) + per-process global quota (`35/min`, `1800/day`) or upstream HTTP `429`. **Known limitation:** `PerUserRoutingRateLimiter` is in-memory per server process; it protects single-instance deployments (e.g., Serverpod Cloud Starter single podlet) but does **not** coordinate across horizontally scaled instances or restarts.
  - `RoutingUnavailableException(reason, message)` — `unconfigured`, `upstream_auth`, `no_route`, `timeout` (`10s`), `upstream_error`, or `invalid_response`.
- **Logging / privacy invariant:** Framework `serverpod_session_log` records endpoint/method/user/timing only (no POST bodies). `RoutingEndpoint` logs only opaque metrics (`profile`, `provider`, `reason`, `elapsedMs`) — never coordinates, destination text, API keys, or upstream payloads.
- **Attribution (mandatory):** `© openrouteservice by HeiGIT | Data from OpenStreetMap contributors` (`CC-BY-SA 4.0` + `ODbL`).

### 9.2 Serverpod `GeocodingEndpoint` (`samanvaya_server/lib/src/geocoding/`)

- **Upstream URL:** `https://api.heigit.org/pelias/v1/search` (`text`, `size`, optional `focus.point.lat`/`lon`).
- **Auth:** `requireLogin => true`. Reuses server-side `openRouteServiceApiKey` in `Authorization` header (never query string).
- **Method:** `Future<GeocodingSearchResponse> searchPlaces(GeocodingSearchRequest request)`
- **Caching & quotas:** Bounded ephemeral in-memory TTL cache (`15 min`, max `100` entries; zero DB/disk persistence), per-user (`10/min`, `60/hr`) + per-process global (`30/min`, `900/day`) sliding-window quota buffered below ORS Pelias free tier (`~1,000 req/day`). *Same single-process distributed limitation as `RoutingEndpoint`.*
- **Typed exceptions:** `GeocodingValidationException`, `GeocodingRateLimitException`, `GeocodingUnavailableException`.
- **Logging / privacy invariant:** Logs only opaque metrics (`count`, `provider`, `reason`, `elapsedMs`) — never query text, focus coordinates, or upstream payloads.

### 9.3 Flutter `RoutingService` (`samanvaya_flutter/lib/core/services/routing_service.dart`)

- **Interface:** `RoutingService.computeRoute({origin, destination, mode, language = 'en'}) → Future<ComputedRoute>`
- **Implementations:**
  - `ServerpodRoutingService.fromClient(client: client)` — checks `client.auth.isAuthenticated` before RPC; maps server exceptions to `RoutingValidationError`, `RoutingRateLimitError`, `RoutingUnavailableError`; never silently falls back to mocks.
  - `MockRoutingService` — deterministic fixture flagged `isMockData: true` with valid waypoint indices for unit/widget tests only.
- **Client models:** `RoutingMode`, `GeoCoordinate`, `RouteInstruction` (with `hasValidIndicesFor(...)`), `ComputedRoute` (with `hasVerifiedManeuverGeometry`).

### 9.4 Flutter `DestinationSearchService` (`samanvaya_flutter/lib/core/services/destination_search_service.dart`)

- **Interface:** `DestinationSearchService.search(String query, {int limit = 5}) → Future<List<DestinationResult>>` + `String get attribution`.
- **Implementations:**
  - `ServerpodDestinationSearchService.fromClient(client: client, focusLocationProvider: ...)` — default live-mode adapter calling authenticated `geocoding.searchPlaces`. Never exposes keys, never falls back to mocks or public Nominatim.
  - `NominatimDestinationSearchService` — explicit-submit-only client adapter retained as a replaceable option (**not** enabled in live mode and not production-compliant by itself across concurrent users or browsers).
  - `MockDestinationSearchService` — deterministic fixture flagged `isMockData: true` for explicit mock mode/tests.
