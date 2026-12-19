# Team Development Checkpoint — Samanvaya

> **Connect Every Sense, Empower Every Ability.**
>
> **Status:** Stage 5.5 Real Serverpod-backed Flutter Service Adapters Complete (branch: `integration`). Member 1's shared interfaces, in-memory mocks, DI container, `AppDependenciesScope` shell contract, `UserPreferences`/`QuickPhrase` Serverpod models + migration (`20261219100158768-preferences-and-quick-phrases`), authenticated RPC endpoints, and real Serverpod-backed Flutter adapters with per-user `shared_preferences` caching are implemented and validated. `main.dart` wiring to Member 4's `SamanvayaHomeShell`, navigation, theme, and feature screen integration remain pending.

## 1. Required Tool Versions

| Tool | Required / Verified Version | Notes |
| --- | --- | --- |
| **Flutter** | `^3.44.4` (verified: `3.50.3` stable) | Matches `samanvaya_flutter/pubspec.yaml` |
| **Dart** | `^3.12.2` (verified: `3.14.3` stable) | Bundled with Flutter |
| **Serverpod CLI** | `4.2.0` (exact match) | Matches `serverpod: 4.2.0` |
| **Git** | Modern Git (verified: `2.54.0`) | Configure a GitHub noreply email locally for this **public** repo |
| **PostgreSQL** | Not required separately for local dev | Serverpod `4.2.0` embeds PostgreSQL automatically |
| **Docker** | Optional | Only for `samanvaya_server/docker-compose.yaml` |

## 2. Clone & Branch Checkout Commands

Repository (PUBLIC): `https://github.com/VahiniMuttineni/superpowers.git`

```sh
git clone https://github.com/VahiniMuttineni/superpowers.git samanvaya
cd samanvaya
git config --local user.email "<YOUR_ID>+<YOUR_USERNAME>@users.noreply.github.com"
dart pub get
dart analyze
```

Check out **only** your assigned branch:
- **Member 1 (Backend & Integration):** `git checkout integration && git pull origin integration`
- **Member 2 (Blind & Visual Assistance):** `git checkout feature/member-2 && git pull origin feature/member-2`
- **Member 3 (Deaf & Sign Communication):** `git checkout feature/member-3 && git pull origin feature/member-3`
- **Member 4 (Environmental & Accessibility):** `git checkout feature/member-4 && git pull origin feature/member-4`

## 3. Stable Routes & Entry Screen Classes (Checkpoint 1 Contract)

| Route Constant | Path | Entry Screen Class | Owner | Target Folder |
| --- | --- | --- | --- | --- |
| `AppRoutes.home` | `/` | `SamanvayaHomeShell` | Member 4 | `lib/navigation/` |
| `AppRoutes.signIn` | `/sign-in` | `SignInScreen` *(preserved)* | Member 1 | `lib/screens/` |
| `AppRoutes.blindAssistance` | `/blind-assistance` | `BlindAssistanceScreen` | Member 2 | `lib/features/blind_assistance/screens/` |
| `AppRoutes.signCommunication` | `/sign-communication` | `SignCommunicationScreen` | Member 3 | `lib/features/sign_communication/screens/` |
| `AppRoutes.environmental` | `/environmental` | `EnvironmentalScreen` | Member 4 | `lib/features/environmental/screens/` |
| `AppRoutes.accessibility` | `/accessibility` | `AccessibilityHomeScreen` | Member 4 | `lib/features/accessibility/screens/` |
| `AppRoutes.accessibilityPreferences` | `/accessibility/preferences` | `AccessibilityProfileScreen` | Member 4 | `lib/features/accessibility/screens/` |
| `AppRoutes.quickPhrases` | `/accessibility/aac` | `QuickPhrasesBoardScreen` | Member 4 | `lib/features/accessibility/screens/` |
| `AppRoutes.visualSchedules` | `/accessibility/schedules` | `VisualScheduleScreen` | Member 4 | `lib/features/accessibility/screens/` |

## 4. Exact Checkpoint 1 Deliverables (Per Member)

**Goal:** Every member works independently using mocks — **no database migration or Serverpod Cloud deployment required before parallel development starts.**

### Member 1 Deliverables (`integration`)
1. [x] `lib/core/config/app_config.dart` & `lib/core/config/app_dependencies.dart` — DI container (`initializeForBootstrap` defaults to mock mode; `useMockServices: false` wires real Serverpod-backed adapters using `client` from `lib/client.dart` or an injected `serverpodClient` without silently falling back to mocks; includes `dispose()`).
2. [x] `lib/core/services/preferences_service.dart` & `mock_preferences_service.dart` — offline-first interface & **in-memory** mock (includes `sensoryFriendlyMode`, `simplifiedLayout`, `version`, `simulateRemoteServerUpdate(...)`, conflict-preserving `resolveConflict`, `wouldDisableAllAlerts`, and `dispose()`).
3. [x] `lib/core/services/quick_phrase_service.dart` & `mock_quick_phrase_service.dart` — abstract interface & **in-memory** mock seeded with 6 English starter AAC phrases (includes validation, ordering, `100`-phrase cap, and `dispose()`).
4. [x] `lib/core/services/accessibility_profile_service.dart` & `mock_accessibility_profile_service.dart` — guest/profile facade & **in-memory** mock.
5. [x] `lib/core/services/app_shell_contract.dart` — `AppShellBuilder` typedef & `AppDependenciesScope` (`InheritedWidget`) ready for Member 4's `SamanvayaHomeShell`.
6. [ ] `lib/main.dart` wiring *(once Member 4 delivers `SamanvayaHomeShell`)*.
7. [x] Stage 5.3 database models & migration: `user_preferences.spy.yaml`, `quick_phrase.spy.yaml`, and migration `20261219100158768-preferences-and-quick-phrases` (applied to local dev DB; `bigint`/`bigserial` columns verified).
8. [x] Stage 5.4 backend RPC endpoints: `UserPreferencesEndpoint` (`client.userPreferences`) and `QuickPhraseEndpoint` (`client.quickPhrase`) implemented, generated, and verified with PostgreSQL-backed integration tests.
9. [x] Stage 5.5 real Serverpod-backed Flutter adapters: `LocalKeyValueStore`, `ServerpodPreferencesService`, `ServerpodQuickPhraseService`, and `ServerpodAccessibilityProfileService` wired into `AppDependencies` for `USE_MOCK_SERVICES=false` with strict guest/user separation, `_sessionEpoch` stale-async guards, `_editRevision` in-flight edit protection, honest offline quick-phrase mutation failures (no mutation queue), and no silent mock fallback.

### Member 2 Deliverables (`feature/member-2`)
1. `BlindAssistanceScreen` placeholder entry screen (renders accessible layout with `loading`/`success`/`error`/`unavailable` preview states).
2. Stub local interfaces + mocks: `CameraService`, `ObjectDetectionService`, `OcrService`, `AnnouncementService`, `HapticFeedbackService`, `ProximityAlertFeedbackService`.
3. Widget test verifying `BlindAssistanceScreen` renders cleanly with mocks.

### Member 3 Deliverables (`feature/member-3`)
1. `SignCommunicationScreen` placeholder entry screen (captions + avatar area + gesture status placeholder).
2. Stub local interfaces + mocks: `SpeechToTextService`, `CommunicationTtsService`, `SignRecognitionService`, `TextToSignService`, `SignAvatarService`, `SignAvatarViewContract`.
3. Directories `assets/avatar/` and `assets/sign_animations/` are ready for bundled avatar & animation assets.
4. Widget test verifying `SignCommunicationScreen` and avatar fallback state with mocks.

### Member 4 Deliverables (`feature/member-4`)
1. `lib/navigation/app_shell.dart` (`SamanvayaHomeShell`) & `lib/app/routes/app_routes.dart` — main navigation linking to all routes above in guest mode.
2. `lib/app/theme/app_theme.dart` — shared accessible theme reacting to `highContrast`, `textScale`, `reduceMotion`, `sensoryFriendlyMode`, and `simplifiedLayout`.
3. Placeholder entry screens: `EnvironmentalScreen`, `AccessibilityHomeScreen`, `AccessibilityProfileScreen`, `QuickPhrasesBoardScreen`, `VisualScheduleScreen`.
4. Stub local interfaces + mocks: `LocationService`, `WeatherService`, `EnvironmentalAlertService`, optional `MotionSensorService`, `VisualScheduleService`, `SensoryModeService`.
5. Widget tests verifying navigation and sensory-friendly theme toggles with `MockPreferencesService`.

## 5. Installed Shared Plugins & Remaining Dependency Evaluation

### Installed in Stage 5.3.1 (Member 1 Managed — `samanvaya_flutter/pubspec.yaml`)

| Package | Resolved Version | Consumers | License | Supported Platforms | Notes |
| --- | --- | --- | --- | --- | --- |
| `camera` | `0.12.2` | Member 2 (`CameraService`), Member 3 (`SignRecognitionService`) | BSD-3-Clause | Android, iOS, Web | Shared camera plugin; optional camera hardware feature on Android |
| `flutter_tts` | `4.2.5` | Member 2 (`AnnouncementService`), Member 3 (`CommunicationTtsService`) | MIT | Android, iOS, Web, macOS, Windows | Shared TTS engine; Android 11+ `<queries>` `TTS_SERVICE` configured |
| `google_mlkit_text_recognition` | `1.0.3` | Member 2 (`OcrService`) | MIT (plugin) / ML Kit ToS | Android (`21+`), iOS (`15.0+`) | On-device Latin/script OCR; fallback to unavailable/mock on web/desktop |
| `tflite_flutter` | `0.12.1` | Member 2 (`ObjectDetectionService`) | Apache-2.0 | Android (`26+`), iOS (`12.0+`, physical device recommended), macOS, Windows, Linux | Selected over `google_mlkit_object_detection` for explicit `"person"` & COCO obstacle labels |
| `web` | `1.1.1` *(direct `>=1.1.0 <1.1.2`)* | Member 3 (avatar Web bridge) | BSD-3-Clause | Web | Previously transitive (`1.1.2`); constrained for Dart `3.12.2` (`sdk: ^3.4.0`) |
| `webview_flutter` | `4.13.1` *(direct `>=4.10.0 <4.14.0`)* | Member 3 (`SignAvatarService` mobile/macOS renderer) | BSD-3-Clause | Android (`19+`), iOS (`12.0+`), macOS | Does **not** support Web; local lockfile resolved transitive `webview_flutter_wkwebview: 3.27.2` (`flutter: >=3.47.0`) on Flutter `3.50.3` |
| `geolocator` | `14.2.0` | Member 4 (`LocationService`) | MIT | Android, iOS, Web, macOS, Windows, Linux | Foreground-only location (`ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION`, `NSLocationWhenInUseUsageDescription`); **no background tracking** |
| `http` | `1.7.0` *(direct `^1.6.0`)* | Member 4 (`WeatherService`) | BSD-3-Clause | All platforms | Previously transitive; promoted to direct dep (`sdk: ^3.5.0`) for Open-Meteo HTTPS requests |
| `sensors_plus` | `7.1.1` | Member 4 (`MotionSensorService`, optional) | BSD-3-Clause | Android, iOS, Web (partial) | Optional motion sensing; gracefully returns unavailable on devices/browsers without sensors |
| `shared_preferences` | `2.5.6` | Member 1 (`PreferencesService`), Member 4 (`VisualScheduleService`, guest phrases) | BSD-3-Clause | Android, iOS, Web, macOS, Windows, Linux | Lightweight local cache; local lockfile resolved transitive `shared_preferences_foundation: 2.6.2` (`flutter: >=3.47.0`) on Flutter `3.50.3` |

> **Transitive CI lockfile limitation:** All direct plugins satisfy Flutter `3.44.4` / Dart `3.12.2`, but `pubspec.lock` is generated on local Flutter `3.50.3` / Dart `3.14.3`, pinning transitive `shared_preferences_foundation 2.6.2`, `webview_flutter_wkwebview 3.27.2`, and 11 pre-existing packages requiring Dart `>=3.13` / Flutter `>=3.47`. CI running `flutter pub get` (without `--enforce-lockfile`) re-resolves transitives dynamically; regenerate `pubspec.lock` on Flutter `3.44.4` or align CI to `3.50.3` in a dedicated PR if strict lockfile enforcement is needed.

### Object Detection Runtime Comparison (`google_mlkit_object_detection` vs `tflite_flutter`)
- **`google_mlkit_object_detection` (`^1.0.3`):** Base model only emits 5 coarse categories (`Home good`, `Fashion good`, `Food`, `Place`, `Plant`) — does **not** label `"person"`, `"chair"`, or specific obstacles without a custom `.tflite` model; Android/iOS only.
- **`tflite_flutter` (`^0.12.1`, selected):** Apache-2.0 runtime (`tensorflow.org`), runs standard COCO `.tflite` detection models (e.g., SSD MobileNet / EfficientDet-Lite0) with explicit `"person"` + common indoor/outdoor obstacle labels and bounding boxes; supports Android (`minSdk 26+`), iOS (physical device), and desktop. **Asset status — still pending:** a verified `.tflite` model and `labels.txt` have not been added to `samanvaya_flutter/assets/blind_assistance/` yet, and no nonexistent assets are declared in `pubspec.yaml`.

### Pending Dependencies (Not Installed Yet)

| Candidate Area | Consumer(s) | Status |
| --- | --- | --- |
| Speech-to-text plugin | Member 3 (`SpeechToTextService`) | Pending platform check (+ `RECORD_AUDIO` / `NSMicrophoneUsageDescription` / `NSSpeechRecognitionUsageDescription`) |
| 3D avatar / animation assets (`assets/avatar/`, `assets/sign_animations/`) | Member 3 | **Pending assets & licensing** (folders contain `.gitkeep` only; not declared in `pubspec.yaml` yet) |

> **Haptics note:** Built-in Flutter `HapticFeedback` is already used by Member 2's `FlutterHapticFeedbackService` — no duplicate vibration plugin required. Android `VIBRATE` permission is already configured.

**Request process:** Never edit `pubspec.yaml`, `pubspec.lock`, or platform permission files directly. Send Member 1 the package/permission name, reason, target platforms, and denied/unsupported fallback behavior.

## 6. Branch Sync & Pull Request Commands

```sh
git fetch origin
git status
git merge origin/integration
dart pub get
dart analyze
dart format --output=none --set-exit-if-changed .
```

Open PRs into **`integration`** (never directly to `main`). Keep PRs small, scoped to owned paths, and free of unrelated formatting changes, secrets, or manual edits to generated Serverpod code. Never force-push shared branches.

## 7. Running Features Independently with Mocks

1. Launch via **Serverpod App Studio** (works in guest mode without signing in or running migrations).
2. Navigate directly via `AppRoutes` (`/blind-assistance`, `/sign-communication`, `/environmental`, `/accessibility`).
3. Run targeted feature tests:
   ```sh
   cd samanvaya_flutter
   flutter test test/features/<module>
   ```

## 8. Checkpoint 1 Acceptance Criteria

- [x] Coordinated folder migration executed cleanly via `git mv` (zero duplicate files).
- [x] Shared core interfaces, in-memory mocks, DI container, and `AppDependenciesScope` compile with `dart analyze` (`No issues found!`) and pass unit tests (`22/22`).
- [ ] All stub screens, feature service interfaces, mocks, `AppRoutes`, `AppTheme`, and `SamanvayaHomeShell` compile cleanly.
- [ ] App launches in guest mode and navigates between all feature routes without an active backend migration or cloud deployment.
- [ ] Every member has pulled Checkpoint 1 from `origin/integration` onto their feature branch.
- [ ] Environmental sound recognition scope decision is recorded before Member 3 commits to it.
