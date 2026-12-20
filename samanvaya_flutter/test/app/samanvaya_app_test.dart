// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/routes/app_routes.dart';
import 'package:samanvaya/core/config/app_config.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/quick_phrase_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/blind_assistance/providers/blind_assistance_controller.dart';
import 'package:samanvaya/features/blind_assistance/screens/blind_assistance_screen.dart';
import 'package:samanvaya/features/blind_assistance/services/announcement_service.dart';
import 'package:samanvaya/features/blind_assistance/services/camera_service.dart';
import 'package:samanvaya/features/blind_assistance/services/haptic_feedback_service.dart';
import 'package:samanvaya/features/blind_assistance/services/object_detection_service.dart';
import 'package:samanvaya/features/blind_assistance/services/ocr_service.dart';
import 'package:samanvaya/features/blind_assistance/services/proximity_alert_feedback_service.dart';
import 'package:samanvaya/features/environmental/models/environmental_state.dart';
import 'package:samanvaya/features/environmental/models/location_models.dart';
import 'package:samanvaya/features/environmental/providers/environmental_controller.dart';
import 'package:samanvaya/features/environmental/screens/environmental_screen.dart';
import 'package:samanvaya/features/environmental/services/location_service.dart';
import 'package:samanvaya/features/environmental/services/weather_service.dart';
import 'package:samanvaya/features/sign_communication/screens/sign_communication_screen.dart';
import 'package:samanvaya/features/sign_communication/services/humanoid_avatar_config.dart';
import 'package:samanvaya/features/sign_communication/services/keyframed_sign_avatar_service.dart';
import 'package:samanvaya/features/sign_communication/services/mock_avatar_stage_transport.dart';
import 'package:samanvaya/features/sign_communication/services/webview_avatar_renderer_adapter.dart';
import 'package:samanvaya/main.dart';
import 'package:samanvaya/navigation/app_shell.dart';

void main() {
  group('resolveBlindAssistanceRuntimeMode', () {
    test('returns mock when isMockMode is true regardless of platform', () {
      expect(
        resolveBlindAssistanceRuntimeMode(
          isMockMode: true,
          isWeb: false,
          targetPlatform: TargetPlatform.android,
        ),
        BlindAssistanceRuntimeMode.mock,
      );
      expect(
        resolveBlindAssistanceRuntimeMode(
          isMockMode: true,
          isWeb: true,
          targetPlatform: TargetPlatform.iOS,
        ),
        BlindAssistanceRuntimeMode.mock,
      );
    });

    test('returns webHybrid on web in live mode', () {
      expect(
        resolveBlindAssistanceRuntimeMode(
          isMockMode: false,
          isWeb: true,
          targetPlatform: TargetPlatform.macOS,
        ),
        BlindAssistanceRuntimeMode.webHybrid,
      );
    });

    test('returns native on Android and iOS in live mode', () {
      expect(
        resolveBlindAssistanceRuntimeMode(
          isMockMode: false,
          isWeb: false,
          targetPlatform: TargetPlatform.android,
        ),
        BlindAssistanceRuntimeMode.native,
      );
      expect(
        resolveBlindAssistanceRuntimeMode(
          isMockMode: false,
          isWeb: false,
          targetPlatform: TargetPlatform.iOS,
        ),
        BlindAssistanceRuntimeMode.native,
      );
    });

    test('returns unsupportedDesktop on non-mobile native desktops', () {
      expect(
        resolveBlindAssistanceRuntimeMode(
          isMockMode: false,
          isWeb: false,
          targetPlatform: TargetPlatform.macOS,
        ),
        BlindAssistanceRuntimeMode.unsupportedDesktop,
      );
    });
  });

  group('SamanvayaApp integration bootstrap', () {
    testWidgets(
      'navigates all four primary tabs with single shared SpeechCoordinator and disposes BlindAssistanceController on exit',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final coordinator = MockSpeechCoordinator();
        final dependencies = AppDependencies.mock(
          config: const AppConfig(useMockServices: true),
          speechCoordinator: coordinator,
        );
        await dependencies.preferencesService.load();
        await dependencies.quickPhraseService.load();

        var blindControllerCreated = 0;
        var blindControllerDisposed = 0;

        await tester.pumpWidget(
          SamanvayaApp(
            dependencies: dependencies,
            ownsDependencies: true,
            blindAssistanceControllerFactory: (deps) {
              blindControllerCreated++;
              return _TrackingMockBlindController(
                deps: deps,
                onDispose: () => blindControllerDisposed++,
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SamanvayaHomeShell), findsOneWidget);
        expect(find.text('Accessibility'), findsWidgets);

        // Tab 0: Blind Assistance mounts and creates exactly one controller.
        await tester.tap(find.text('Blind'));
        await tester.pumpAndSettle();
        expect(find.byType(BlindAssistanceScreen), findsOneWidget);
        expect(blindControllerCreated, 1);
        expect(blindControllerDisposed, 0);
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.blindAssistance,
              text: 'Blind check',
              priority: SpeechPriority.automatic,
            ),
          ),
          SpeechOutcome.completed,
        );

        // Tab 1: Sign Communication disposes Blind controller & shifts owner.
        await tester.tap(find.text('Sign'));
        await tester.pumpAndSettle();
        expect(find.byType(SignCommunicationScreen), findsOneWidget);
        expect(blindControllerDisposed, 1);
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.blindAssistance,
              text: 'Late blind alert',
              priority: SpeechPriority.automatic,
            ),
          ),
          SpeechOutcome.skippedInactiveModule,
        );

        // Tab 2: Environmental renders mock mode in USE_MOCK_SERVICES=true.
        await tester.tap(find.text('Environment'));
        await tester.pumpAndSettle();
        final envScreen = tester.widget<EnvironmentalScreen>(
          find.byType(EnvironmentalScreen),
        );
        expect(envScreen.useLiveServices, isFalse);
        expect(envScreen.showMockControls, isTrue);
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.environmental,
              text: 'Env check',
              priority: SpeechPriority.automatic,
            ),
          ),
          SpeechOutcome.completed,
        );

        // Returning to Accessibility opens secondary /sign-in mock notice honestly.
        await tester.tap(find.text('Accessibility'));
        await tester.pumpAndSettle();
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.environmental,
              text: 'Late env alert',
              priority: SpeechPriority.automatic,
            ),
          ),
          SpeechOutcome.skippedInactiveModule,
        );

        // /sign-in route opens secondary mock notice honestly via profile icon / route.
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.pushNamed(AppRoutes.signIn);
        await tester.pumpAndSettle();
        expect(find.text('Backend authentication disabled'), findsOneWidget);
        expect(find.textContaining('Simulate'), findsNothing);

        await tester.tap(find.text('Back to Samanvaya'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('shell_profile_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('shell_open_sign_in_button')),
          findsNothing,
        );

        // Unmounting SamanvayaApp disposes owned AppDependencies.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'AppRoutes configures live EnvironmentalScreen when isMockMode is false',
      (tester) async {
        final mockDeps = AppDependencies.mock();
        final dependencies = AppDependencies(
          config: const AppConfig(useMockServices: false),
          preferencesService: mockDeps.preferencesService,
          quickPhraseService: mockDeps.quickPhraseService,
          accessibilityProfileService: mockDeps.accessibilityProfileService,
          speechCoordinator: MockSpeechCoordinator(),
          isMockMode: false,
        );
        addTearDown(() {
          dependencies.dispose();
          mockDeps.speechCoordinator?.dispose();
        });

        await tester.pumpWidget(
          SamanvayaHomeShell(
            dependencies: dependencies,
            initialTabIndex: 2,
          ),
        );
        await tester.pump();

        final envScreen = tester.widget<EnvironmentalScreen>(
          find.byType(EnvironmentalScreen),
        );
        expect(envScreen.useLiveServices, isTrue);
        expect(envScreen.showMockControls, isFalse);

        // Verify named /environmental route also receives live flags.
        final route =
            AppRoutes.onGenerateRoute(
                  const RouteSettings(name: AppRoutes.environmental),
                  dependencies: dependencies,
                  homeShell: const SizedBox.shrink(),
                )
                as MaterialPageRoute<dynamic>;
        final built = route.builder(
          tester.element(find.byType(SamanvayaHomeShell)),
        );
        expect(built, isA<EnvironmentalScreen>());
        final routedEnv = built as EnvironmentalScreen;
        expect(routedEnv.useLiveServices, isTrue);
        expect(routedEnv.showMockControls, isFalse);

        // Drain SensorsPlusMotionService's 2s availability timeout timer cleanly.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Accessibility Hub uses shared QuickPhraseService and SpeechCoordinator without outdated preview strings',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final coordinator = MockSpeechCoordinator();
        final dependencies = AppDependencies.mock(
          speechCoordinator: coordinator,
        );
        await dependencies.preferencesService.load();
        await dependencies.quickPhraseService.load();
        await dependencies.preferencesService.update(
          dependencies.preferencesService.state.value.current.copyWith(
            audioAlertsEnabled: false,
          ),
        );

        await tester.pumpWidget(
          SamanvayaApp(
            dependencies: dependencies,
            ownsDependencies: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Local preview controls emit callbacks'),
          findsNothing,
        );
        expect(find.text('Quick phrases (local preview)'), findsNothing);
        expect(
          find.textContaining('waits for the shared TTS contract'),
          findsNothing,
        );

        // Add a phrase via the shared service; Hub updates from the same source.
        final created = await dependencies.quickPhraseService.add(
          const QuickPhraseDraft(
            label: 'Stage 5.7A Check',
            phraseText: 'Shared phrase speaks immediately',
            category: 'general',
            isFavorite: true,
          ),
        );
        await tester.pumpAndSettle();

        final tile = find.byKey(ValueKey<String>('hub_phrase_${created.id}'));
        expect(tile, findsOneWidget);
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pumpAndSettle();

        expect(coordinator.spokenRequests, hasLength(1));
        expect(
          coordinator.spokenRequests.single.owner,
          SpeechOwner.aacCommunication,
        );
        expect(
          coordinator.spokenRequests.single.priority,
          SpeechPriority.explicit,
        );
        expect(
          coordinator.spokenRequests.single.text,
          'Shared phrase speaks immediately',
        );
      },
    );

    testWidgets(
      'Environmental GPS denied state exposes Allow location access and invokes getCurrentLocation once',
      (tester) async {
        final location = _PromptingDeniedLocationService();
        final controller = EnvironmentalController(
          locationService: location,
          weatherService: MockWeatherService(
            scenario: MockWeatherScenario.pleasant,
          ),
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: EnvironmentalScreen(
              controller: controller,
              showMockControls: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(controller.state.status, EnvironmentalStatus.error);
        expect(location.getCurrentCalls, 0);

        final allowButton = find.byKey(
          const Key('request_location_permission_button'),
        );
        expect(allowButton, findsOneWidget);
        await tester.ensureVisible(allowButton);
        await tester.tap(allowButton);
        await tester.pumpAndSettle();

        expect(location.getCurrentCalls, 1);
        expect(controller.state.status, EnvironmentalStatus.success);
        expect(controller.state.location, isNotNull);
      },
    );

    testWidgets(
      'EnvironmentalScreen reflects visualAlertsEnabled updates from shared PreferencesService',
      (tester) async {
        final dependencies = AppDependencies.mock();
        await dependencies.preferencesService.load();
        final controller = EnvironmentalController(
          locationService: MockLocationService(),
          weatherService: MockWeatherService(
            scenario: MockWeatherScenario.extremeHeat,
          ),
        );
        addTearDown(() {
          controller.dispose();
          dependencies.dispose();
        });

        await tester.pumpWidget(
          SamanvayaHomeShell(
            dependencies: dependencies,
            initialTabIndex: 2,
            environmentalBuilder: (_) => EnvironmentalScreen(
              controller: controller,
              showMockControls: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(controller.state.visibleAlerts, isNotEmpty);
        await dependencies.preferencesService.update(
          dependencies.preferencesService.state.value.current.copyWith(
            visualAlertsEnabled: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(controller.state.visibleAlerts, isEmpty);
      },
    );

    testWidgets(
      'Live captions panel explicitly labels simulated captions when microphone STT is not connected',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: SignCommunicationScreen(
              speechToTextService: null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Real-Time Captions'), findsOneWidget);
        expect(find.text('SIMULATED SPEECH-TO-TEXT (DEMO)'), findsOneWidget);
        expect(find.text('Simulated · No Mic'), findsOneWidget);
        expect(
          find.textContaining(
            'Microphone speech recognition is not yet connected',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Externally injected KeyframedSignAvatarService initializes cleanly without post-frame race',
      (tester) async {
        final transport = MockAvatarStageTransport(provideFakeWidget: true);
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: _MinimalAvatarAssetBundle(),
          allowTemporaryFixtureFallback: false,
        );
        final avatarService = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
          supportedVocabulary: const <String>[],
        );
        addTearDown(avatarService.dispose);

        expect(avatarService.isRendererReady, isFalse);

        await tester.pumpWidget(
          MaterialApp(
            home: SignCommunicationScreen(
              initialMode: SignCommunicationMode.textToSign,
              signAvatarService: avatarService,
            ),
          ),
        );
        await tester.pump();
        // Caller-owned avatar is not double-initialized by a competing post-frame callback.
        expect(avatarService.isRendererReady, isFalse);

        await tester.runAsync(() => avatarService.preloadAssets());
        await tester.pumpAndSettle();

        expect(transport.mounted, isTrue);
        expect(avatarService.isRendererReady, isTrue);
      },
    );
  });
}

class _MinimalAvatarAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == HumanoidAvatarAssets.realisticAvatarPath) {
      return ByteData.sublistView(
        Uint8List.fromList(const [0x67, 0x6C, 0x54, 0x46]),
      );
    }
    throw FlutterError('Asset not bundled in test: $key');
  }
}

class _PromptingDeniedLocationService implements LocationService {
  LocationPermissionState _permission = LocationPermissionState.denied;
  int getCurrentCalls = 0;

  @override
  Future<LocationPermissionState> checkPermission() async => _permission;

  @override
  Future<LocationSnapshot?> getCurrentLocation() async {
    getCurrentCalls++;
    _permission = LocationPermissionState.granted;
    return LocationSnapshot(
      latitude: 17.3850,
      longitude: 78.4867,
      accuracyMeters: 20,
      capturedAt: DateTime.utc(2026, 12, 19),
    );
  }
}

class _TrackingMockBlindController extends BlindAssistanceController {
  _TrackingMockBlindController({
    required AppDependencies deps,
    required this.onDispose,
  }) : super(
         cameraService: MockCameraService(),
         objectDetectionService: MockObjectDetectionService(),
         ocrService: MockOcrService(),
         announcementService: MockAnnouncementService(),
         hapticFeedbackService: MockHapticFeedbackService(),
         proximityAlertFeedbackService: MockProximityAlertFeedbackService(),
         preferencesService: deps.preferencesService,
         ownsServices: true,
       );

  final VoidCallback onDispose;

  @override
  void dispose() {
    onDispose();
    super.dispose();
  }
}
