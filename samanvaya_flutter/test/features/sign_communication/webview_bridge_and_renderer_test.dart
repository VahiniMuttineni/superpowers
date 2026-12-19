import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

class _TestSignAssetBundle extends CachingAssetBundle {
  static final Map<String, String> _syntheticClips = {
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
  };

  @override
  Future<ByteData> load(String key) async {
    final synthetic = _syntheticClips[key];
    if (synthetic != null) {
      return ByteData.sublistView(utf8.encode(synthetic));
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

void main() {
  group('JavaScript bridge protocol & temporary GLB fixture', () {
    test('serializes commands and parses valid vs malformed JS events', () {
      const cmd = AvatarStageCommand(AvatarStageCommandType.setHighContrast, {
        'enabled': true,
      });
      final decoded = jsonDecode(cmd.toJsonString()) as Map<String, dynamic>;
      expect(decoded['type'], 'setHighContrast');
      expect((decoded['payload'] as Map)['enabled'], isTrue);

      final initEvent = AvatarStageEvent.tryParse(
        '{"type":"initialized","payload":{"mappedBones":5,"missingBones":0}}',
      );
      expect(initEvent?.type, AvatarStageEventType.initialized);
      expect(initEvent?.payload['mappedBones'], 5);

      final completedEvent = AvatarStageEvent.tryParse(
        '{"type":"clipCompleted","payload":{"clipId":"HOME"}}',
      );
      expect(completedEvent?.type, AvatarStageEventType.clipCompleted);
      expect(completedEvent?.clipId, 'HOME');

      final errorEvent = AvatarStageEvent.tryParse(
        '{"type":"error","payload":{"code":"avatar_load_failed","message":"Bad GLB"}}',
      );
      expect(errorEvent?.type, AvatarStageEventType.error);
      expect(errorEvent?.errorCode, 'avatar_load_failed');
      expect(errorEvent?.errorMessage, 'Bad GLB');

      expect(AvatarStageEvent.tryParse('not json'), isNull);
      expect(AvatarStageEvent.tryParse('{"type":"unknownEvent"}'), isNull);
      expect(AvatarStageEvent.tryParse(12345), isNull);
    });

    test('builds valid binary glTF 2.0 temporary humanoid fixture', () {
      final bytes = TemporaryHumanoidGlbFixture.buildBytes();
      expect(bytes.length, greaterThan(1024));
      // glTF binary magic header: 'glTF' (0x46546C67 LE)
      final data = ByteData.sublistView(bytes);
      expect(data.getUint32(0, Endian.little), 0x46546C67);
      expect(data.getUint32(4, Endian.little), 2);
      expect(data.getUint32(8, Endian.little), bytes.length);

      final ascii = utf8.decode(bytes, allowMalformed: true);
      expect(ascii, contains('mixamorig:LeftArm'));
      expect(ascii, contains('mixamorig:RightHandThumb1'));
      expect(ascii, contains('TemporaryHumanoidSkin'));
    });
  });

  group('WebViewAvatarRendererAdapter bridge lifecycle', () {
    test(
      'mounts stage, delivers Three.js vendor scripts, and signals readiness',
      () async {
        final transport = MockAvatarStageTransport(provideFakeWidget: true);
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: _TestSignAssetBundle(),
        );
        final defaultPose = await IslAnimationLoader(
          bundle: _TestSignAssetBundle(),
        ).loadClip('assets/sign_animations/default_pose.json');

        await adapter.initialize(
          avatarAssetPath: TemporaryHumanoidGlbFixture.assetPath,
          defaultPose: defaultPose,
        );

        expect(adapter.isReady, isTrue);
        expect(transport.mounted, isTrue);
        expect(transport.mountedHtml, contains('SamanvayaAvatarStage'));
        expect(transport.mountedThreeJsSource, isNotNull);
        expect(transport.mountedGltfLoaderSource, isNotNull);
        expect(transport.sentCommands.first.type, AvatarStageCommandType.init);
        expect(
          (transport.sentCommands.first.payload['avatarBase64'] as String),
          isNotEmpty,
        );
        expect(adapter.buildView(), isNotNull);

        await adapter.dispose();
        expect(adapter.isReady, isFalse);
        expect(transport.disposed, isTrue);
        expect(
          transport.sentCommands.last.type,
          AvatarStageCommandType.dispose,
        );
      },
    );

    test(
      'delivers sequential playClip, neutral reset, pause/resume/stop, and toggles',
      () async {
        final transport = MockAvatarStageTransport();
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: _TestSignAssetBundle(),
        );
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          animationLoader: IslAnimationLoader(bundle: _TestSignAssetBundle()),
          unsupportedHoldDuration: Duration.zero,
          interSignPause: Duration.zero,
        );

        final sequence = BundledTextToSignService(
          wordEntries: const [
            BundledIslWordEntry(
              gloss: 'HOME',
              assetPath: 'assets/sign_animations/words/HOME.json',
              durationMs: 1600,
              triggers: ['home'],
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
        ).convert('Home doctor you');
        await service.preloadAssets();
        await service.syncPreferences(highContrast: true, reduceMotion: true);
        await service.playSequence(sequence.tokens);

        final commandTypes = transport.sentCommands.map((c) => c.type).toList();
        expect(
          commandTypes,
          containsAllInOrder([
            AvatarStageCommandType.init,
            AvatarStageCommandType.setHighContrast,
            AvatarStageCommandType.setReduceMotion,
            AvatarStageCommandType.resetToNeutral,
            AvatarStageCommandType.playClip,
            AvatarStageCommandType.resetToNeutral,
            AvatarStageCommandType.playClip,
            AvatarStageCommandType.resetToNeutral,
          ]),
        );

        final playCommands = transport.sentCommands
            .where((c) => c.type == AvatarStageCommandType.playClip)
            .toList();
        expect(
          playCommands.map((c) => (c.payload['clip'] as Map)['id']).toList(),
          ['HOME', 'YOU'],
        );

        await adapter.pause();
        await adapter.resume();
        await service.stop();

        expect(
          transport.sentCommands.map((c) => c.type),
          containsAll([
            AvatarStageCommandType.pause,
            AvatarStageCommandType.resume,
            AvatarStageCommandType.stop,
          ]),
        );

        await service.dispose();
      },
    );

    test(
      'handles renderer errors, mount crashes, missing models, and platform unavailability',
      () async {
        // 1. WebGL init failure reported over JS channel
        final initErrAdapter = WebViewAvatarRendererAdapter(
          transport: MockAvatarStageTransport(simulateInitError: true),
          assetBundle: _TestSignAssetBundle(),
        );
        final defaultPose = await IslAnimationLoader(
          bundle: _TestSignAssetBundle(),
        ).loadClip('assets/sign_animations/default_pose.json');

        await expectLater(
          initErrAdapter.initialize(
            avatarAssetPath: TemporaryHumanoidGlbFixture.assetPath,
            defaultPose: defaultPose,
          ),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        expect(initErrAdapter.isReady, isFalse);
        await initErrAdapter.dispose();

        // 2. Missing model asset path
        final missingModelAdapter = WebViewAvatarRendererAdapter(
          transport: MockAvatarStageTransport(),
          assetBundle: _TestSignAssetBundle(),
        );
        await expectLater(
          missingModelAdapter.initialize(
            avatarAssetPath: 'assets/avatar/does_not_exist.glb',
            defaultPose: defaultPose,
          ),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        await missingModelAdapter.dispose();

        // 3. Model parse error from Three.js GLTFLoader
        final parseErrAdapter = WebViewAvatarRendererAdapter(
          transport: MockAvatarStageTransport(simulateMissingModelError: true),
          assetBundle: _TestSignAssetBundle(),
        );
        await expectLater(
          parseErrAdapter.initialize(
            avatarAssetPath: TemporaryHumanoidGlbFixture.assetPath,
            defaultPose: defaultPose,
          ),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        await parseErrAdapter.dispose();

        // 4. WebView mount crash
        final mountCrashAdapter = WebViewAvatarRendererAdapter(
          transport: MockAvatarStageTransport(simulateMountCrash: true),
          assetBundle: _TestSignAssetBundle(),
        );
        await expectLater(
          mountCrashAdapter.initialize(
            avatarAssetPath: TemporaryHumanoidGlbFixture.assetPath,
            defaultPose: defaultPose,
          ),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        await mountCrashAdapter.dispose();

        // 5. Headless / missing platform WebView implementation fails gracefully
        final platformTransport = createPlatformAvatarStageTransport();
        final platformAdapter = WebViewAvatarRendererAdapter(
          transport: platformTransport,
          assetBundle: _TestSignAssetBundle(),
        );
        await expectLater(
          platformAdapter.initialize(
            avatarAssetPath: TemporaryHumanoidGlbFixture.assetPath,
            defaultPose: defaultPose,
          ),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        await platformAdapter.dispose();
      },
    );

    testWidgets(
      'SignAvatarViewContract renders live view when available and static fallback on renderer error',
      (tester) async {
        final transport = MockAvatarStageTransport(provideFakeWidget: true);
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: _TestSignAssetBundle(),
        );
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          animationLoader: IslAnimationLoader(bundle: _TestSignAssetBundle()),
        );
        await service.preloadAssets();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: service,
                  sourceText: 'Home doctor',
                  rendererAvailable: true,
                ),
              ),
            ),
          ),
        );

        expect(
          find.byKey(const ValueKey<String>('mock-avatar-stage-view')),
          findsOneWidget,
        );
        expect(find.text('Source text: Home doctor'), findsOneWidget);

        // When rendererAvailable flips false, accessible fallback replaces WebView.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: service,
                  sourceText: 'Home doctor',
                  rendererAvailable: false,
                  highContrast: true,
                  reduceMotion: true,
                ),
              ),
            ),
          ),
        );

        expect(
          find.byKey(const ValueKey<String>('mock-avatar-stage-view')),
          findsNothing,
        );
        expect(find.text('Unavailable'), findsOneWidget);
        expect(find.text('Reduced Motion'), findsOneWidget);
        expect(find.text('Source text: Home doctor'), findsOneWidget);
        expect(
          find.textContaining('3D renderer unavailable'),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await service.dispose();
      },
    );
  });
}
