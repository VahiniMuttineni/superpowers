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

Member 1's shared mock services are **implemented and in-memory** (data resets on app restart). Real Serverpod-backed mode is **not** implemented yet — passing `AppConfig(useMockServices: false)` (or `--dart-define=USE_MOCK_SERVICES=false`) throws `UnimplementedError` instead of silently falling back to mocks.

```dart
final deps = await AppDependencies.initializeForBootstrap(); // default mock mode
addTearDown(deps.dispose); // releases ValueNotifiers in tests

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
- **Android:** `minSdk = 26` (`android/app/build.gradle.kts`); `CAMERA`, `VIBRATE`, optional `<uses-feature android:name="android.hardware.camera" android:required="false"/>`, and `<queries>` `android.intent.action.TTS_SERVICE` (`AndroidManifest.xml`).
- **iOS:** Deployment target `15.0` (already set in `project.pbxproj`); `NSCameraUsageDescription` (`Info.plist`).
- **Not added yet:** `RECORD_AUDIO` / `NSMicrophoneUsageDescription` / `NSSpeechRecognitionUsageDescription` (add during Member 3 STT integration) and foreground location permissions (add during Member 4 GPS integration).

### Camera Lifecycle Rules (Members 2 & 3)
- Only **one** active `CameraController` should hold the camera hardware at a time.
- Pause/dispose camera resources on `AppLifecycleState.inactive` / `paused`, and re-initialize safely on `resumed` while the feature screen is visible.
- Release the camera completely when navigating away from `/blind-assistance` or `/sign-communication` so the other module can claim it cleanly.
- Never save raw camera frames to disk or PostgreSQL by default.

### Permission Handling Rules
- Request camera permission only when the user opens/starts a live camera feature (never at cold startup or in guest demo mode).
- Distinguish **denied** (show retry prompt) from **permanently denied** (offer guidance to OS settings + fallback to Demo/Mock mode).
- Keep all UI accessible with clear status banners when hardware or permissions are unavailable.

### TTS Coordination Rules (Members 2 & 3)
- Both `AnnouncementService` (Member 2) and `CommunicationTtsService` (Member 3) share `flutter_tts`.
- Stop/cancel active speech when switching feature screens (`stop()` in `dispose()`).
- Use `interrupt: true` only for urgent obstacle/proximity alerts; honor `PreferencesService.audioAlertsEnabled` and `voiceLocale ?? preferredLanguage` (default `'en'`).

### Supported Platforms Matrix

| Capability | Android (`26+`) | iOS (`15.0+`) | Web | Desktop (macOS/Win/Linux) |
| --- | --- | --- | --- | --- |
| `camera` | Supported (physical device) | Supported (physical device) | Supported (browser API) | Mock/unavailable |
| `flutter_tts` | Supported | Supported | Supported | macOS/Windows supported |
| `google_mlkit_text_recognition` | Supported | Supported | Unavailable (use mock) | Unavailable (use mock) |
| `tflite_flutter` | Supported (`26+`) | Supported (physical device recommended) | Unavailable (use mock) | Supported (runtime) |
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
