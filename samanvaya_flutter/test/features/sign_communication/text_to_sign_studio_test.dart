import 'dart:convert';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';
import 'package:samanvaya/features/sign_communication/widgets/text_to_sign_panel.dart';

class _StudioAssetBundle extends CachingAssetBundle {
  static String _clipJson(String id, double rad) => jsonEncode({
    'id': id,
    'category': 'word',
    'durationMs': 400,
    'stages': [
      [
        {
          'bone': 'mixamorigLeftArm',
          'property': 'rotation',
          'axis': 'z',
          'targetRadians': rad,
          'direction': rad < 0 ? '-' : '+',
        },
      ],
    ],
  });

  static final Map<String, String> _jsonAssets = {
    'assets/sign_animations/default_pose.json': _clipJson('DEFAULT', 0.0),
    'assets/sign_animations/words/HOME.json': _clipJson('HOME', -0.4),
    'assets/sign_animations/words/YOU.json': _clipJson('YOU', -0.6),
    'assets/sign_animations/alphabets/H.json': _clipJson('H', -0.2),
    'assets/sign_animations/alphabets/I.json': _clipJson('I', -0.3),
  };

  @override
  Future<ByteData> load(String key) async {
    final jsonText = _jsonAssets[key];
    if (jsonText != null) {
      return ByteData.sublistView(utf8.encode(jsonText));
    }
    if (key == HumanoidAvatarAssets.realisticAvatarPath) {
      return ByteData.sublistView(Uint8List(1024));
    }
    if (key == HumanoidAvatarAssets.stageHtmlAssetPath) {
      return ByteData.sublistView(utf8.encode(AvatarStageHtmlFallback.html));
    }
    if (key == HumanoidAvatarAssets.threeJsAssetPath ||
        key == HumanoidAvatarAssets.gltfLoaderAssetPath) {
      return ByteData.sublistView(utf8.encode('// mock'));
    }
    throw FlutterError('Missing asset: $key');
  }
}

void main() {
  group('IslGestureLibrary expandable 11-category architecture', () {
    test(
      'exposes all 11 categories honestly with zero fake verified clips',
      () {
        final unavailable = BundledTextToSignService.unavailable();
        final library = IslGestureLibrary.fromTextToSignService(unavailable);

        expect(IslGestureCategory.values.length, 11);
        expect(library.verifiedCount, 0);
        expect(library.pendingReviewCount, 4);
        expect(library.demoCount, 1);
        expect(library.fingerspellingCount, 0);
        expect(library.unsupportedCount, greaterThan(0));
        expect(library.categorySummaries.length, 11);
        for (final entry in library.entries) {
          expect(entry.id, isNotEmpty);
          expect(entry.gloss, isNotEmpty);
          expect(entry.requiredBones, isNotEmpty);
          expect(entry.durationMs, greaterThan(0));
          expect(entry.startPoseId, isNotEmpty);
          expect(entry.endPoseId, isNotEmpty);
          expect(entry.license, isNotEmpty);
          expect(entry.sourceAttribution, isNotEmpty);
          expect(entry.isVerifiedIsl, isFalse);
          if (!const {
            'HELLO',
            'THANK_YOU',
            'GOOD_MORNING',
            'GOOD_NIGHT',
          }.contains(entry.gloss)) {
            expect(entry.assetPath, isNull);
          } else {
            expect(
              entry.islValidationStatus,
              IslValidationStatus.pendingReview,
            );
          }
        }
      },
    );

    test(
      'separates HELLO from NAMASTE and keeps unreviewed clips out of verifiedIsl',
      () {
        final bundled = BundledTextToSignService(
          wordEntries: const [
            BundledIslWordEntry(
              gloss: 'HOME',
              assetPath: 'assets/sign_animations/words/HOME.json',
              durationMs: 1200,
              triggers: ['home'],
            ),
            BundledIslWordEntry(
              gloss: 'NAMASTE',
              assetPath: 'assets/sign_animations/words/NAMASTE.json',
              durationMs: 1200,
              triggers: ['namaste'],
              isSignerValidated: true,
            ),
          ],
          alphabetEntries: const [
            BundledIslAlphabetEntry(
              letter: 'H',
              assetPath: 'assets/sign_animations/alphabets/H.json',
              durationMs: 900,
            ),
          ],
          isAnimationPackAvailable: true,
        );
        final library = IslGestureLibrary.fromTextToSignService(bundled);
        expect(library.verifiedCount, 1);
        // HOME (unreviewed bundled) + HELLO, THANK_YOU, GOOD_MORNING, GOOD_NIGHT drafts.
        expect(library.pendingReviewCount, 5);
        expect(library.fingerspellingCount, 1);
        expect(library.demoCount, 1);

        final greetings = library.entriesForCategory(
          IslGestureCategory.greetings,
        );
        expect(greetings.any((e) => e.gloss == 'HELLO'), isTrue);
        expect(greetings.any((e) => e.gloss == 'NAMASTE'), isTrue);
      },
    );

    test(
      'never reports unsupported HELLO as successfully translated or played',
      () async {
        final transport = MockAvatarStageTransport(provideFakeWidget: true);
        final bundle = _StudioAssetBundle();
        final avatar = KeyframedSignAvatarService(
          rendererAdapter: WebViewAvatarRendererAdapter(
            transport: transport,
            assetBundle: bundle,
            allowTemporaryFixtureFallback: false,
          ),
          animationLoader: IslAnimationLoader(bundle: bundle),
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
          unsupportedHoldDuration: Duration.zero,
        );
        // Default supportedVocabulary must be empty — never claim excluded clips exist.
        expect(avatar.supportedVocabulary, isEmpty);

        final controller = TextToSignController(
          textToSignService: BundledTextToSignService.unavailable(),
          signAvatarService: avatar,
        );

        await controller.initialize();
        await controller.convertAndPlay('hello');

        // Production result stays strictly unsupported/unverified; only the
        // separate Pending Review draft plays with explicit disclosure.
        expect(controller.lastResult?.tokens.single.gloss, 'HELLO');
        expect(controller.lastResult?.tokens.single.isSupported, isFalse);
        expect(controller.lastResult?.tokens.single.assetPath, isNull);
        expect(controller.hasActivePendingDraft, isTrue);
        expect(
          controller.statusInfo.message,
          contains('Pending ISL Review – Not Validated'),
        );
        expect(
          controller.tokenResolutions.single.summaryStatus,
          IslGestureValidationStatus.pendingReviewDraft,
        );
        expect(
          controller.tokenResolutions.single.validationStatus,
          IslValidationStatus.pendingReview,
        );
        expect(
          controller.tokenResolutions.single.isVerifiedPlayableIsl,
          isFalse,
        );

        // Truly missing word (NAMASTE) remains strict unsupported fallback.
        transport.sentCommands.clear();
        await controller.convertAndPlay('namaste');
        expect(controller.lastResult?.tokens.single.gloss, 'NAMASTE');
        expect(controller.lastResult?.tokens.single.isSupported, isFalse);
        expect(controller.statusInfo.status, SignFeatureStatus.unavailable);
        expect(
          avatar.playbackState.value.status,
          SignAvatarPlaybackStatus.unsupportedFallback,
        );
        expect(
          avatar.playbackState.value.status,
          isNot(SignAvatarPlaybackStatus.completed),
        );
        expect(avatar.playbackState.value.progress, 0.0);
        expect(
          transport.sentCommands.where(
            (c) => c.type == AvatarStageCommandType.playClip,
          ),
          isEmpty,
        );

        final resolution = controller.tokenResolutions.single;
        expect(resolution.mappingStatus, IslMappingStatus.mappedToGloss);
        expect(resolution.animationStatus, AnimationAssetStatus.missingAsset);
        expect(resolution.validationStatus, IslValidationStatus.unvalidated);
        expect(resolution.isVerifiedPlayableIsl, isFalse);

        // MockSignAvatarService must likewise never emit completed when 0 clips played.
        final mockAvatar = MockSignAvatarService(
          stepDurationOverride: Duration.zero,
        );
        await mockAvatar.playSequence(const [
          SignToken(
            gloss: 'HELLO',
            assetPath: null,
            durationMs: 1200,
            isSupported: false,
          ),
        ]);
        expect(
          mockAvatar.playbackState.value.status,
          SignAvatarPlaybackStatus.unsupportedFallback,
        );
        expect(mockAvatar.playbackState.value.progress, 0.0);
        await mockAvatar.dispose();

        // Phase 1 mock metadata mapping ("hello" -> "NAMASTE") must still report
        // missing asset & unvalidated — never verified playable ISL.
        final mockRes = IslGestureLibrary.resolveToken(
          const MockTextToSignService().convert('hello').tokens.single,
          isMockMode: true,
          usesFingerspellingFallback: false,
          sourceWord: 'hello',
        );
        expect(mockRes.mappingStatus, IslMappingStatus.synonymMapped);
        expect(mockRes.animationStatus, AnimationAssetStatus.missingAsset);
        expect(mockRes.validationStatus, IslValidationStatus.unvalidated);
        expect(mockRes.isVerifiedPlayableIsl, isFalse);

        controller.dispose();
        await avatar.dispose();
      },
    );
  });

  group('Text-to-Sign Studio speed, camera & full playback controls', () {
    test(
      'forwards playback speed and camera presets over the Three.js bridge',
      () async {
        final transport = MockAvatarStageTransport(provideFakeWidget: true);
        final bundle = _StudioAssetBundle();
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: bundle,
          allowTemporaryFixtureFallback: false,
        );
        final avatar = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          animationLoader: IslAnimationLoader(bundle: bundle),
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
          interSignPause: Duration.zero,
          unsupportedHoldDuration: Duration.zero,
        );
        final controller = TextToSignController(
          textToSignService: BundledTextToSignService(
            wordEntries: const [
              BundledIslWordEntry(
                gloss: 'HOME',
                assetPath: 'assets/sign_animations/words/HOME.json',
                durationMs: 400,
                triggers: ['home'],
                isSignerValidated: true,
              ),
              BundledIslWordEntry(
                gloss: 'YOU',
                assetPath: 'assets/sign_animations/words/YOU.json',
                durationMs: 400,
                triggers: ['you'],
                isSignerValidated: true,
              ),
            ],
            alphabetEntries: const [
              BundledIslAlphabetEntry(
                letter: 'H',
                assetPath: 'assets/sign_animations/alphabets/H.json',
                durationMs: 300,
              ),
              BundledIslAlphabetEntry(
                letter: 'I',
                assetPath: 'assets/sign_animations/alphabets/I.json',
                durationMs: 300,
              ),
            ],
            isAnimationPackAvailable: true,
          ),
          signAvatarService: avatar,
        );

        await controller.initialize();
        await controller.setPlaybackSpeed(1.5);
        await controller.setCameraViewMode('handsCloseup');
        expect(controller.playbackSpeed, 1.5);
        expect(controller.cameraViewMode, 'handsCloseup');
        expect(
          transport.sentCommands.any(
            (c) =>
                c.type == AvatarStageCommandType.setPlaybackSpeed &&
                c.payload['speed'] == 1.5,
          ),
          isTrue,
        );
        expect(
          transport.sentCommands.any(
            (c) =>
                c.type == AvatarStageCommandType.setCameraView &&
                c.payload['mode'] == 'handsCloseup',
          ),
          isTrue,
        );

        // Empty input reports explicit error without calling playClip.
        await controller.convertAndPlay('   ');
        expect(controller.statusInfo.status, SignFeatureStatus.error);

        // Multiple supported words play sequentially.
        await controller.convertAndPlay('home you');
        expect(
          transport.sentCommands
              .where((c) => c.type == AvatarStageCommandType.playClip)
              .length,
          2,
        );

        // Unsupported word with fingerspelling enabled uses A-Z fallback.
        controller.setAllowFingerspellingFallback(true);
        await controller.convertAndPlay('hi');
        expect(controller.usedFingerspellingFallback, isTrue);
        expect(controller.playbackTokens.map((t) => t.gloss), ['H', 'I']);

        controller.dispose();
        await avatar.dispose();
      },
    );

    testWidgets(
      'default screen never references missing isl_namaste.glb and keeps avatar stage visible for unsupported words',
      (tester) async {
        final transport = MockAvatarStageTransport(provideFakeWidget: true);
        final bundle = _StudioAssetBundle();
        final avatar = KeyframedSignAvatarService(
          rendererAdapter: WebViewAvatarRendererAdapter(
            transport: transport,
            assetBundle: bundle,
            allowTemporaryFixtureFallback: false,
          ),
          animationLoader: IslAnimationLoader(bundle: bundle),
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
          unsupportedHoldDuration: const Duration(milliseconds: 50),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: SignCommunicationScreen(
              initialMode: SignCommunicationMode.textToSign,
              signAvatarService: avatar,
            ),
          ),
        );
        await tester.runAsync(() => avatar.preloadAssets());
        await tester.pumpAndSettle();

        expect(find.text('Text to Sign'), findsOneWidget);
        expect(find.text('STARTER ISL PHRASES'), findsNothing);
        expect(find.text('Hello appointment'), findsNothing);
        expect(
          find.textContaining('No verified ISL animation clips are currently'),
          findsNothing,
        );
        expect(find.text('Clips Pending License'), findsOneWidget);
        expect(
          find.ancestor(
            of: find.byKey(const ValueKey<String>('mock-avatar-stage-view')),
            matching: find.byType(IgnorePointer),
          ),
          findsWidgets,
        );
        expect(
          find.text('Convert your message into Indian Sign Language.'),
          findsOneWidget,
        );
        expect(
          find.text('Type a word, sentence or message...'),
          findsOneWidget,
        );
        expect(find.text('Play'), findsOneWidget);
        expect(find.text('Pause'), findsOneWidget);
        expect(find.text('Resume'), findsOneWidget);
        expect(find.text('Stop'), findsOneWidget);
        expect(find.text('Replay'), findsOneWidget);
        expect(find.text('Speed'), findsOneWidget);
        expect(find.text('Full Body'), findsOneWidget);
        expect(find.text('Upper Body'), findsOneWidget);
        expect(find.text('Hands'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('mock-avatar-stage-view')),
          findsOneWidget,
        );

        // Translate "Hello" -> Pending ISL Review draft with CC BY 4.0 attribution.
        final signInput = find.descendant(
          of: find.byType(TextToSignPanel),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(signInput);
        await tester.enterText(signInput, 'Hello');
        await tester.ensureVisible(find.text('Translate to Sign'));
        await tester.tap(find.text('Translate to Sign'));
        await tester.pump();
        expect(find.textContaining('isl_namaste.glb'), findsNothing);
        expect(find.text('HELLO (Pending Review Draft)'), findsOneWidget);
        expect(find.text('Pending ISL Review – Not Validated'), findsWidgets);
        expect(find.textContaining('AI4Bharat INCLUDE'), findsWidgets);
        expect(find.textContaining('CC BY 4.0'), findsWidgets);
        expect(find.text('Verified ISL Animation'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('mock-avatar-stage-view')),
          findsOneWidget,
        );

        // Translate "Namaste" -> honest unsupported fallback, 0 animated / 1 requested.
        await tester.ensureVisible(signInput);
        await tester.enterText(signInput, 'Namaste');
        await tester.ensureVisible(find.text('Translate to Sign'));
        await tester.tap(find.text('Translate to Sign'));
        await tester.pump();
        expect(find.text('NAMASTE (Fallback)'), findsOneWidget);
        expect(find.text('Unsupported Vocabulary'), findsWidgets);
        expect(find.text('State: Text Fallback'), findsOneWidget);
        expect(find.text('0 animated / 1 requested'), findsOneWidget);
        expect(
          find.text('No animation available for "NAMASTE"'),
          findsOneWidget,
        );
        expect(find.text('State: Completed'), findsNothing);
        expect(find.text('Playing Now'), findsNothing);
        expect(
          find.textContaining(
            'Mapping: Mapped Gloss · Animation: Missing Asset · Validation: Unvalidated',
          ),
          findsOneWidget,
        );

        // Expand Gesture Library -> all 11 category labels visible.
        await tester.ensureVisible(find.text('GESTURE LIBRARY'));
        await tester.tap(find.text('GESTURE LIBRARY'));
        await tester.pumpAndSettle();
        for (final category in IslGestureCategory.values) {
          expect(find.text(category.label), findsOneWidget);
        }

        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        await tester.pumpWidget(const SizedBox.shrink());
        await avatar.dispose();
      },
    );

    testWidgets(
      'keeps full vertical studio overflow-free on desktop, tablet, and mobile with highContrast & reduceMotion',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1.0;

        for (final size in const [
          Size(1280, 900),
          Size(720, 1024),
          Size(360, 780),
        ]) {
          final transport = MockAvatarStageTransport(provideFakeWidget: true);
          final avatar = KeyframedSignAvatarService(
            rendererAdapter: WebViewAvatarRendererAdapter(
              transport: transport,
              assetBundle: _StudioAssetBundle(),
              allowTemporaryFixtureFallback: false,
            ),
            preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
            unsupportedHoldDuration: Duration.zero,
          );
          tester.view.physicalSize = size;
          await tester.pumpWidget(
            MaterialApp(
              home: SignCommunicationScreen(
                initialMode: SignCommunicationMode.textToSign,
                signAvatarService: avatar,
                config: const SignCommunicationConfig(
                  highContrast: true,
                  reduceMotion: true,
                  textScale: 1.5,
                ),
              ),
            ),
          );
          await tester.runAsync(() => avatar.preloadAssets());
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await avatar.dispose();
        }
      },
    );
  });
}
