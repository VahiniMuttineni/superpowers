import 'dart:convert';
import 'dart:io';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

class _SyntheticClipAssetBundle extends CachingAssetBundle {
  _SyntheticClipAssetBundle({this.omitAnimations = false});

  final bool omitAnimations;

  static final Map<String, String> _clips = {
    'assets/sign_animations/default_pose.json': jsonEncode({
      'id': 'DEFAULT_POSE',
      'category': 'default_pose',
      'durationMs': 400,
      'stages': [
        [
          {
            'bone': 'mixamorigLeftArm',
            'property': 'rotation',
            'axis': 'x',
            'targetRadians': 0.0,
            'direction': '+',
          },
        ],
      ],
    }),
    'assets/sign_animations/words/HOME.json': jsonEncode({
      'gloss': 'HOME',
      'category': 'word',
      'durationMs': 1600,
      'stages': [
        [
          {
            'bone': 'mixamorigLeftArm',
            'property': 'rotation',
            'axis': 'x',
            'targetRadians': -0.5,
            'direction': '-',
          },
        ],
        [
          {
            'bone': 'mixamorigLeftArm',
            'property': 'rotation',
            'axis': 'x',
            'targetRadians': 0.0,
            'direction': '+',
          },
        ],
      ],
    }),
    'assets/sign_animations/words/TIME.json': jsonEncode({
      'gloss': 'TIME',
      'category': 'word',
      'durationMs': 1900,
      'stages': [
        [
          {
            'bone': 'mixamorigRightArm',
            'property': 'rotation',
            'axis': 'x',
            'targetRadians': -0.4,
            'direction': '-',
          },
        ],
      ],
    }),
    'assets/sign_animations/words/YOU.json': jsonEncode({
      'gloss': 'YOU',
      'category': 'word',
      'durationMs': 1200,
      'stages': [
        [
          {
            'bone': 'mixamorigRightArm',
            'property': 'rotation',
            'axis': 'x',
            'targetRadians': -0.6,
            'direction': '-',
          },
        ],
      ],
    }),
    'assets/sign_animations/alphabets/A.json': jsonEncode({
      'gloss': 'A',
      'category': 'alphabet_fingerspelling',
      'isWordTranslation': false,
      'durationMs': 900,
      'stages': [
        [
          {
            'bone': 'mixamorigRightHand',
            'property': 'rotation',
            'axis': 'z',
            'targetRadians': 0.3,
            'direction': '+',
          },
        ],
      ],
    }),
    'assets/sign_animations/alphabets/B.json': jsonEncode({
      'gloss': 'B',
      'category': 'alphabet_fingerspelling',
      'isWordTranslation': false,
      'durationMs': 900,
      'stages': [
        [
          {
            'bone': 'mixamorigRightHand',
            'property': 'rotation',
            'axis': 'z',
            'targetRadians': -0.3,
            'direction': '-',
          },
        ],
      ],
    }),
  };

  @override
  Future<ByteData> load(String key) async {
    if (omitAnimations &&
        key.startsWith('assets/sign_animations/') &&
        key != 'assets/sign_animations/isl_vocabulary_manifest.json') {
      throw FlutterError('Excluded Sign-Kit animation asset: $key');
    }
    final clipJson = omitAnimations ? null : _clips[key];
    if (clipJson != null) {
      return ByteData.sublistView(utf8.encode(clipJson));
    }
    final direct = File(key);
    final file = direct.existsSync() ? direct : File('samanvaya_flutter/$key');
    if (!file.existsSync()) {
      throw FlutterError('Asset not found: $key');
    }
    final bytes = file.readAsBytesSync();
    return ByteData.sublistView(bytes);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final data = await load(key);
    return utf8.decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }
}

BundledTextToSignService _buildSyntheticBundledService() {
  return BundledTextToSignService(
    wordEntries: const [
      BundledIslWordEntry(
        gloss: 'HOME',
        assetPath: 'assets/sign_animations/words/HOME.json',
        durationMs: 1600,
        triggers: ['home'],
        isSignerValidated: true,
      ),
      BundledIslWordEntry(
        gloss: 'TIME',
        assetPath: 'assets/sign_animations/words/TIME.json',
        durationMs: 1900,
        triggers: ['time'],
        isSignerValidated: true,
      ),
      BundledIslWordEntry(
        gloss: 'YOU',
        assetPath: 'assets/sign_animations/words/YOU.json',
        durationMs: 1200,
        triggers: ['you'],
        isSignerValidated: true,
      ),
    ],
    alphabetEntries: const [
      BundledIslAlphabetEntry(
        letter: 'A',
        assetPath: 'assets/sign_animations/alphabets/A.json',
        durationMs: 900,
      ),
      BundledIslAlphabetEntry(
        letter: 'B',
        assetPath: 'assets/sign_animations/alphabets/B.json',
        durationMs: 900,
      ),
    ],
  );
}

void main() {
  group('Animation JSON parsing & bone mapping', () {
    test('parses synthetic default_pose, HOME, and A JSON files', () async {
      final loader = IslAnimationLoader(bundle: _SyntheticClipAssetBundle());

      final defaultPose = await loader.loadClip(
        'assets/sign_animations/default_pose.json',
      );
      final homeClip = await loader.loadClip(
        'assets/sign_animations/words/HOME.json',
      );
      final alphaAClip = await loader.loadClip(
        'assets/sign_animations/alphabets/A.json',
      );

      expect(defaultPose.id, 'DEFAULT_POSE');
      expect(defaultPose.stages.length, 1);
      expect(homeClip.id, 'HOME');
      expect(homeClip.stages.length, 2);
      expect(homeClip.isWordTranslation, isTrue);
      expect(alphaAClip.id, 'A');
      expect(alphaAClip.stages.length, 1);
      expect(alphaAClip.isWordTranslation, isFalse);
    });

    test('rejects malformed animation JSON cleanly', () {
      expect(
        () => IslAnimationLoader.parseClipJson('{"id":"BAD","stages":[]}'),
        throwsA(isA<SignCommunicationServiceException>()),
      );
      expect(
        () => IslAnimationLoader.parseClipJson(
          '{"id":"BAD","stages":[[{"bone":"mixamorigLeftArm","property":"scale","axis":"x","targetRadians":1.0,"direction":"+"}]]}',
        ),
        throwsA(isA<SignCommunicationServiceException>()),
      );
      expect(
        () => IslAnimationLoader.parseClipJson(
          '{"id":"BAD","stages":[[{"bone":"mixamorigLeftArm","property":"rotation","axis":"w","targetRadians":1.0,"direction":"+"}]]}',
        ),
        throwsA(isA<SignCommunicationServiceException>()),
      );
      expect(
        () => IslAnimationLoader.parseClipJson(
          '{"id":"BAD","stages":[[{"bone":"mixamorigLeftArm","property":"rotation","axis":"x","targetRadians":1.0,"direction":"*"}]]}',
        ),
        throwsA(isA<SignCommunicationServiceException>()),
      );
    });

    test(
      'validates valid and invalid bone names against colon-prefixed rigs',
      () {
        const mapper = AvatarBoneMapper();
        const rigNodes = [
          'mixamorig:Neck',
          'mixamorig:LeftArm',
          'mixamorig:LeftForeArm',
          'mixamorig:RightArm',
          'mixamorig:RightHandThumb1',
        ];

        expect(mapper.isValidBoneIdentifier('mixamorigLeftArm'), isTrue);
        expect(mapper.isValidBoneIdentifier('mixamorig:LeftArm'), isTrue);
        expect(mapper.isValidBoneIdentifier(''), isFalse);
        expect(mapper.isValidBoneIdentifier('unknownBone'), isFalse);

        expect(
          mapper.resolveBoneInRig('mixamorigRightArm', rigNodes),
          'mixamorig:RightArm',
        );
        expect(mapper.resolveBoneInRig('invalidBone', rigNodes), isNull);

        final invalidClip = IslAnimationClip(
          id: 'TEST',
          category: 'word',
          durationMs: 1000,
          stages: [
            [
              const IslKeyframeStep(
                bone: 'mixamorigLeftArm',
                property: IslBoneProperty.rotation,
                axis: IslBoneAxis.x,
                targetRadians: 0.5,
                direction: IslStepDirection.positive,
              ),
              const IslKeyframeStep(
                bone: 'notARealBone',
                property: IslBoneProperty.rotation,
                axis: IslBoneAxis.x,
                targetRadians: 0.5,
                direction: IslStepDirection.positive,
              ),
            ],
          ],
        );

        final validation = mapper.validateClipForRig(invalidClip, rigNodes);
        expect(validation.isFullyCompatible, isFalse);
        expect(
          validation.resolvedBones['mixamorigLeftArm'],
          'mixamorig:LeftArm',
        );
        expect(validation.invalidBones, ['notARealBone']);
      },
    );
  });

  group('KeyframedSignAvatarService playback lifecycle', () {
    test(
      'plays tokens sequentially without overlap and resets neutral between signs',
      () async {
        final renderer = MockAvatarRendererAdapter(stepDelay: Duration.zero);
        final service = KeyframedSignAvatarService(
          rendererAdapter: renderer,
          animationLoader: IslAnimationLoader(
            bundle: _SyntheticClipAssetBundle(),
          ),
          unsupportedHoldDuration: Duration.zero,
          interSignPause: Duration.zero,
        );

        final bundled = _buildSyntheticBundledService();
        final sequence = bundled.convert('Home you');

        await service.preloadAssets();
        await service.playSequence(sequence.tokens);

        expect(renderer.playedClipIds, ['HOME', 'YOU']);
        expect(renderer.callLog, [
          'initialize:${HumanoidAvatarAssets.realisticAvatarPath}',
          'applyDefaultPose:DEFAULT_POSE',
          'stop',
          'resetToNeutral:DEFAULT_POSE',
          'playClip:HOME',
          'resetToNeutral:DEFAULT_POSE',
          'playClip:YOU',
          'resetToNeutral:DEFAULT_POSE',
        ]);
        expect(
          service.playbackState.value.status,
          SignAvatarPlaybackStatus.completed,
        );
        expect(service.playbackState.value.progress, 1.0);

        await service.dispose();
      },
    );

    test('supports pause, resume, and stop during playback', () async {
      final renderer = MockAvatarRendererAdapter(
        stepDelay: const Duration(milliseconds: 25),
      );
      final service = KeyframedSignAvatarService(
        rendererAdapter: renderer,
        animationLoader: IslAnimationLoader(
          bundle: _SyntheticClipAssetBundle(),
        ),
        unsupportedHoldDuration: Duration.zero,
        interSignPause: Duration.zero,
      );

      final sequence = _buildSyntheticBundledService().convert('Home time');
      await service.preloadAssets();

      final playFuture = service.playSequence(sequence.tokens);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(
        service.playbackState.value.status,
        SignAvatarPlaybackStatus.playing,
      );

      await service.pause();
      expect(
        service.playbackState.value.status,
        SignAvatarPlaybackStatus.paused,
      );
      expect(renderer.isPaused, isTrue);

      await service.resume();
      expect(
        service.playbackState.value.status,
        SignAvatarPlaybackStatus.playing,
      );
      expect(renderer.isPaused, isFalse);

      await playFuture;
      expect(
        service.playbackState.value.status,
        SignAvatarPlaybackStatus.completed,
      );

      // Verify stop interrupts active playback and returns avatar to idle + neutral.
      final secondRun = service.playSequence(sequence.tokens);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await service.stop();
      await secondRun;

      expect(service.playbackState.value.status, SignAvatarPlaybackStatus.idle);
      expect(renderer.callLog.last, 'resetToNeutral:DEFAULT_POSE');

      await service.dispose();
    });

    test('handles unsupported words explicitly without skipping', () async {
      final renderer = MockAvatarRendererAdapter(stepDelay: Duration.zero);
      final service = KeyframedSignAvatarService(
        rendererAdapter: renderer,
        animationLoader: IslAnimationLoader(
          bundle: _SyntheticClipAssetBundle(),
        ),
        unsupportedHoldDuration: Duration.zero,
        interSignPause: Duration.zero,
      );

      final observedStatuses = <SignAvatarPlaybackState>[];
      service.playbackState.addListener(() {
        observedStatuses.add(service.playbackState.value);
      });

      final sequence = _buildSyntheticBundledService().convert(
        'Home doctor you',
      );
      expect(sequence.unsupportedWords, ['doctor']);

      await service.playSequence(sequence.tokens);

      expect(renderer.playedClipIds, ['HOME', 'YOU']);
      final fallbackStates = observedStatuses
          .where(
            (s) => s.status == SignAvatarPlaybackStatus.unsupportedFallback,
          )
          .toList();
      expect(fallbackStates.length, 1);
      expect(fallbackStates.single.activeToken?.gloss, 'DOCTOR');
      expect(fallbackStates.single.activeToken?.isSupported, isFalse);

      await service.dispose();
    });

    test(
      'prioritizes word signs and applies A-Z fingerspelling fallback when enabled',
      () async {
        final renderer = MockAvatarRendererAdapter(stepDelay: Duration.zero);
        final avatarService = KeyframedSignAvatarService(
          rendererAdapter: renderer,
          animationLoader: IslAnimationLoader(
            bundle: _SyntheticClipAssetBundle(),
          ),
          unsupportedHoldDuration: Duration.zero,
          interSignPause: Duration.zero,
        );
        final controller = TextToSignController(
          textToSignService: _buildSyntheticBundledService(),
          signAvatarService: avatarService,
          allowFingerspellingFallback: true,
        );

        await controller.initialize();
        await controller.convertAndPlay('Home ab');

        // Word sign HOME plays directly; unsupported word "ab" fingerspells A -> B.
        expect(renderer.playedClipIds, ['HOME', 'A', 'B']);
        // Unsupported word information is strictly preserved.
        expect(controller.lastResult?.unsupportedWords, ['ab']);
        expect(controller.usedFingerspellingFallback, isTrue);
        expect(controller.fingerspelledWords, ['AB']);
        expect(
          controller.statusInfo.message,
          contains('not a grammatical ISL sentence'),
        );

        controller.dispose();
        await avatarService.dispose();
      },
    );

    test(
      'surfaces missing avatar asset and renderer init failures cleanly',
      () async {
        final missingAssetRenderer = MockAvatarRendererAdapter(
          simulateMissingAvatarAsset: true,
        );
        final missingAssetService = KeyframedSignAvatarService(
          rendererAdapter: missingAssetRenderer,
          animationLoader: IslAnimationLoader(
            bundle: _SyntheticClipAssetBundle(),
          ),
        );

        await expectLater(
          missingAssetService.preloadAssets(),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        expect(
          missingAssetService.playbackState.value.status,
          SignAvatarPlaybackStatus.error,
        );
        expect(
          missingAssetService.playbackState.value.errorMessage,
          contains('Avatar model asset not found'),
        );
        await missingAssetService.dispose();

        final initFailRenderer = MockAvatarRendererAdapter(
          simulateInitFailure: true,
        );
        final initFailService = KeyframedSignAvatarService(
          rendererAdapter: initFailRenderer,
          animationLoader: IslAnimationLoader(
            bundle: _SyntheticClipAssetBundle(),
          ),
        );

        await expectLater(
          initFailService.preloadAssets(),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        expect(
          initFailService.playbackState.value.status,
          SignAvatarPlaybackStatus.error,
        );
        expect(
          initFailService.playbackState.value.errorMessage,
          contains('initialization failed'),
        );
        await initFailService.dispose();
      },
    );

    test(
      'surfaces unavailable state cleanly when Sign-Kit animation JSONs are excluded',
      () async {
        final renderer = MockAvatarRendererAdapter(stepDelay: Duration.zero);
        final missingClipService = KeyframedSignAvatarService(
          rendererAdapter: renderer,
          animationLoader: IslAnimationLoader(
            bundle: _SyntheticClipAssetBundle(omitAnimations: true),
          ),
        );

        expect(await missingClipService.hasAvailableClipPack(), isFalse);
        await expectLater(
          missingClipService.preloadAssets(),
          throwsA(
            isA<SignCommunicationServiceException>().having(
              (e) => e.isUnavailable,
              'isUnavailable',
              isTrue,
            ),
          ),
        );
        expect(
          missingClipService.playbackState.value.status,
          SignAvatarPlaybackStatus.error,
        );
        expect(
          missingClipService.playbackState.value.errorMessage,
          contains('excluded pending licensing'),
        );

        final controller = TextToSignController(
          textToSignService: BundledTextToSignService(),
          signAvatarService: missingClipService,
        );
        await controller.initialize();
        expect(controller.statusInfo.status, SignFeatureStatus.unavailable);

        await controller.convertAndPlay('Home');
        expect(controller.statusInfo.status, SignFeatureStatus.unavailable);
        expect(controller.playbackTokens.single.isSupported, isFalse);

        controller.dispose();
        await missingClipService.dispose();
      },
    );

    test('disposes renderer and playback resources safely', () async {
      final renderer = MockAvatarRendererAdapter(
        stepDelay: const Duration(milliseconds: 20),
      );
      final service = KeyframedSignAvatarService(
        rendererAdapter: renderer,
        animationLoader: IslAnimationLoader(
          bundle: _SyntheticClipAssetBundle(),
        ),
      );
      await service.preloadAssets();

      final run = service.playSequence(
        _buildSyntheticBundledService().convert('Home you').tokens,
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await service.dispose();
      await run;

      expect(renderer.isDisposed, isTrue);
      // Calling stop or dispose again after disposal is a safe no-op.
      await service.stop();
      await service.dispose();
    });
  });

  group('SignAvatarViewContract accessible fallback', () {
    testWidgets(
      'displays readable sign, gloss, preserved source text, and unavailable state when renderer fails',
      (tester) async {
        final renderer = MockAvatarRendererAdapter(simulateInitFailure: true);
        final service = KeyframedSignAvatarService(
          rendererAdapter: renderer,
          animationLoader: IslAnimationLoader(
            bundle: _SyntheticClipAssetBundle(),
          ),
        );
        var retried = false;

        try {
          await service.preloadAssets();
        } catch (_) {}

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: service,
                  sourceText: 'Home doctor soon',
                  rendererAvailable: false,
                  highContrast: true,
                  reduceMotion: true,
                  onRetry: () => retried = true,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Playback Error'), findsOneWidget);
        expect(find.text('Reduced Motion'), findsOneWidget);
        expect(find.text('ISL · Fallback'), findsOneWidget);
        expect(find.text('Source text: Home doctor soon'), findsOneWidget);
        expect(
          find.textContaining(
            'WebGL / 3D avatar renderer initialization failed',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Retry'));
        expect(retried, isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        await service.dispose();
      },
    );
  });
}
