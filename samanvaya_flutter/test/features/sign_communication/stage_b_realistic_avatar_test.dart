import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

class _LargeGlbTestAssetBundle extends CachingAssetBundle {
  _LargeGlbTestAssetBundle({
    this.largeGlbBytes,
    this.omitRealisticGlb = false,
  });

  final Uint8List? largeGlbBytes;
  final bool omitRealisticGlb;

  @override
  Future<ByteData> load(String key) async {
    if (key == HumanoidAvatarAssets.realisticAvatarPath) {
      if (omitRealisticGlb) {
        throw FlutterError('Asset not registered: $key');
      }
      final bytes = largeGlbBytes ?? Uint8List(300 * 1024);
      return ByteData.sublistView(bytes);
    }
    if (key == HumanoidAvatarAssets.stageHtmlAssetPath) {
      return ByteData.sublistView(
        Uint8List.fromList(utf8.encode(AvatarStageHtmlFallback.html)),
      );
    }
    if (key == HumanoidAvatarAssets.threeJsAssetPath ||
        key == HumanoidAvatarAssets.gltfLoaderAssetPath) {
      return ByteData.sublistView(
        Uint8List.fromList(utf8.encode('// mock vendor script')),
      );
    }
    throw FlutterError('Asset not found: $key');
  }
}

List<String> _extractSkinJointNamesFromGlb(Uint8List raw) {
  final bd = ByteData.sublistView(raw);
  final magic = bd.getUint32(0, Endian.little);
  expect(magic, 0x46546C67, reason: 'Expected glTF binary magic');
  final version = bd.getUint32(4, Endian.little);
  expect(version, 2, reason: 'Expected glTF 2.0');
  final jsonLen = bd.getUint32(12, Endian.little);
  final jsonText = utf8.decode(Uint8List.sublistView(raw, 20, 20 + jsonLen));
  final gltf = jsonDecode(jsonText) as Map<String, dynamic>;
  expect(gltf['extensionsUsed'], isNull);
  final skins = gltf['skins'] as List<dynamic>;
  final nodes = gltf['nodes'] as List<dynamic>;
  final joints = (skins.first as Map<String, dynamic>)['joints'] as List;
  return joints
      .map(
        (idx) => (nodes[idx as int] as Map<String, dynamic>)['name'] as String,
      )
      .toList();
}

class _DeferredIframeTransport implements AvatarStageTransport {
  _DeferredIframeTransport({
    this.supported = true,
    this.failMount = false,
  });

  final bool supported;
  final bool failMount;

  final StreamController<AvatarStageEvent> _events =
      StreamController<AvatarStageEvent>.broadcast();
  final ValueNotifier<int> _viewRevision = ValueNotifier<int>(0);
  final Completer<void> iframeLoaded = Completer<void>();
  final List<String> timeline = [];
  final List<AvatarStageCommand> sentCommands = [];

  bool registered = false;
  bool contentWindowReady = false;
  bool disposed = false;

  @override
  bool get isSupported => supported;

  @override
  ValueListenable<int> get viewRevision => _viewRevision;

  @override
  Stream<AvatarStageEvent> get events => _events.stream;

  @override
  Widget? buildView({Key? key}) {
    if (disposed || !registered) {
      return null;
    }
    return SizedBox(
      key: key ?? const ValueKey<String>('deferred-iframe-view'),
      width: 100,
      height: 100,
    );
  }

  @override
  Future<void> mountStage({
    required String htmlContent,
    String? threeJsSource,
    String? gltfLoaderSource,
  }) async {
    if (disposed) {
      return;
    }
    timeline.add('registerView');
    registered = true;
    _viewRevision.value++;
    if (failMount) {
      _events.add(
        const AvatarStageEvent(
          type: AvatarStageEventType.error,
          payload: {
            'code': 'webview_mount_failed',
            'message': 'Simulated iframe mount failure.',
          },
        ),
      );
      return;
    }
    await iframeLoaded.future;
    if (disposed) {
      return;
    }
    contentWindowReady = true;
    timeline.add('iframeLoaded');
  }

  @override
  Future<void> sendCommand(AvatarStageCommand command) async {
    if (disposed) {
      return;
    }
    if (!contentWindowReady) {
      throw StateError(
        'Command "${command.type.name}" sent before iframe onLoad / contentWindow ready!',
      );
    }
    timeline.add('cmd:${command.type.name}');
    sentCommands.add(command);
    if (command.type == AvatarStageCommandType.init) {
      scheduleMicrotask(() {
        if (!disposed && !_events.isClosed) {
          _events.add(
            const AvatarStageEvent(
              type: AvatarStageEventType.initialized,
              payload: {'mappedBones': 37, 'missingBones': 0},
            ),
          );
        }
      });
    }
  }

  @override
  Future<void> dispose() async {
    if (disposed) {
      return;
    }
    disposed = true;
    if (!iframeLoaded.isCompleted) {
      iframeLoaded.complete();
    }
    if (!_events.isClosed) {
      unawaited(_events.close());
    }
  }
}

class _CountingAssetBundle extends CachingAssetBundle {
  int loadCalls = 0;

  @override
  Future<ByteData> load(String key) async {
    loadCalls++;
    throw FlutterError('Should not load $key on unsupported platform');
  }
}

void main() {
  const expectedUnrealAliases = <String, String>{
    'mixamorigNeck': 'neck_01',
    'mixamorigLeftArm': 'upperarm_l',
    'mixamorigLeftForeArm': 'lowerarm_l',
    'mixamorigLeftHand': 'hand_l',
    'mixamorigLeftHandThumb1': 'thumb_01_l',
    'mixamorigLeftHandThumb2': 'thumb_02_l',
    'mixamorigLeftHandThumb3': 'thumb_03_l',
    'mixamorigLeftHandIndex1': 'index_01_l',
    'mixamorigLeftHandIndex2': 'index_02_l',
    'mixamorigLeftHandIndex3': 'index_03_l',
    'mixamorigLeftHandMiddle1': 'middle_01_l',
    'mixamorigLeftHandMiddle2': 'middle_02_l',
    'mixamorigLeftHandMiddle3': 'middle_03_l',
    'mixamorigLeftHandRing1': 'ring_01_l',
    'mixamorigLeftHandRing2': 'ring_02_l',
    'mixamorigLeftHandRing3': 'ring_03_l',
    'mixamorigLeftHandPinky1': 'pinky_01_l',
    'mixamorigLeftHandPinky2': 'pinky_02_l',
    'mixamorigLeftHandPinky3': 'pinky_03_l',
    'mixamorigRightArm': 'upperarm_r',
    'mixamorigRightForeArm': 'lowerarm_r',
    'mixamorigRightHand': 'hand_r',
    'mixamorigRightHandThumb1': 'thumb_01_r',
    'mixamorigRightHandThumb2': 'thumb_02_r',
    'mixamorigRightHandThumb3': 'thumb_03_r',
    'mixamorigRightHandIndex1': 'index_01_r',
    'mixamorigRightHandIndex2': 'index_02_r',
    'mixamorigRightHandIndex3': 'index_03_r',
    'mixamorigRightHandMiddle1': 'middle_01_r',
    'mixamorigRightHandMiddle2': 'middle_02_r',
    'mixamorigRightHandMiddle3': 'middle_03_r',
    'mixamorigRightHandRing1': 'ring_01_r',
    'mixamorigRightHandRing2': 'ring_02_r',
    'mixamorigRightHandRing3': 'ring_03_r',
    'mixamorigRightHandPinky1': 'pinky_01_r',
    'mixamorigRightHandPinky2': 'pinky_02_r',
    'mixamorigRightHandPinky3': 'pinky_03_r',
  };

  group('Stage B CC0 humanoid avatar & 37 bone aliases', () {
    test('maps all 37 Unreal-style signing bones against the real CC0 GLB', () {
      const mapper = AvatarBoneMapper();
      final glbFile = File(HumanoidAvatarAssets.realisticAvatarPath);
      expect(glbFile.existsSync(), isTrue);

      final rawBytes = glbFile.readAsBytesSync();
      expect(rawBytes.length, HumanoidAvatarAssets.realisticAvatarByteSize);

      final jointNames = _extractSkinJointNamesFromGlb(rawBytes);
      expect(jointNames.length, 55);

      expect(expectedUnrealAliases.length, 37);
      for (final entry in expectedUnrealAliases.entries) {
        expect(
          mapper.resolveBoneInRig(entry.key, jointNames),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }

      final neutralCheck = mapper.validateClipForRig(
        HumanoidAvatarAssets.neutralPoseClip(),
        jointNames,
      );
      expect(neutralCheck.isFullyCompatible, isTrue);
      expect(neutralCheck.invalidBones, isEmpty);

      final demoCheck = mapper.validateClipForRig(
        HumanoidAvatarAssets.technicalTestPoseClip(),
        jointNames,
      );
      expect(demoCheck.isFullyCompatible, isTrue);
      expect(demoCheck.invalidBones, isEmpty);
      expect(demoCheck.resolvedBones.length, greaterThanOrEqualTo(20));
    });

    test('keeps avatar_stage.html and embedded fallback synced', () {
      final diskHtml = File(
        HumanoidAvatarAssets.stageHtmlAssetPath,
      ).readAsStringSync();
      expect(AvatarStageHtmlFallback.html, diskHtml);
      expect(diskHtml, contains('#F7F4EA'));
      expect(diskHtml, contains('0xF7F4EA'));
      expect(diskHtml, contains('0x0B0B0E'));
      expect(diskHtml, contains('sRGBEncoding'));
      expect(diskHtml, contains('avatarChunkStart'));
      expect(diskHtml, contains('avatarChunk'));
      expect(diskHtml, contains('useUploadedAvatar'));
      for (final alias in expectedUnrealAliases.values) {
        expect(diskHtml, contains("'$alias'"));
      }
    });
  });

  group('Chunked & URL GLB transport optimization', () {
    test(
      'uploads GLBs >256 KB in safe chunks and preserves exact bytes',
      () async {
        final payload = Uint8List.fromList(
          List<int>.generate(300 * 1024, (i) => i % 251),
        );
        final transport = MockAvatarStageTransport(provideFakeWidget: true);
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: _LargeGlbTestAssetBundle(largeGlbBytes: payload),
          allowTemporaryFixtureFallback: false,
        );

        await adapter.initialize(
          avatarAssetPath: HumanoidAvatarAssets.realisticAvatarPath,
          defaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );

        expect(adapter.isReady, isTrue);
        final startCmd = transport.sentCommands.first;
        expect(startCmd.type, AvatarStageCommandType.avatarChunkStart);
        expect(startCmd.payload['totalBytes'], payload.length);

        final chunks = transport.sentCommands
            .where((c) => c.type == AvatarStageCommandType.avatarChunk)
            .toList();
        expect(chunks.length, startCmd.payload['totalChunks']);
        expect(chunks.length, greaterThan(1));

        final reconstructed = BytesBuilder(copy: false);
        for (final chunkCmd in chunks) {
          final data = chunkCmd.payload['data'] as String;
          expect(data.length, lessThanOrEqualTo(132 * 1024));
          reconstructed.add(base64Decode(data));
        }
        expect(reconstructed.toBytes(), payload);

        final initCmd = transport.sentCommands.firstWhere(
          (c) => c.type == AvatarStageCommandType.init,
        );
        expect(initCmd.payload['useUploadedAvatar'], isTrue);
        expect(initCmd.payload['avatarBase64'], isNull);

        await adapter.dispose();
      },
    );

    test('supports direct avatarUrl loading without base64 payloads', () async {
      final transport = MockAvatarStageTransport(provideFakeWidget: true);
      final adapter = WebViewAvatarRendererAdapter(
        transport: transport,
        assetBundle: _LargeGlbTestAssetBundle(omitRealisticGlb: true),
        allowTemporaryFixtureFallback: false,
        avatarUrl: 'https://example.invalid/samanvaya_office_man_cc0.glb',
      );

      await adapter.initialize(
        avatarAssetPath: HumanoidAvatarAssets.realisticAvatarPath,
        defaultPose: HumanoidAvatarAssets.neutralPoseClip(),
      );

      expect(adapter.isReady, isTrue);
      expect(transport.sentCommands.single.type, AvatarStageCommandType.init);
      expect(
        transport.sentCommands.single.payload['avatarUrl'],
        'https://example.invalid/samanvaya_office_man_cc0.glb',
      );
      expect(transport.sentCommands.single.payload['avatarBase64'], isNull);
      await adapter.dispose();
    });
  });

  group('KeyframedSignAvatarService technical demo & fallback', () {
    test(
      'plays, pauses, resumes, and stops the technical test pose honestly',
      () async {
        final adapter = MockAvatarRendererAdapter(
          stepDelay: const Duration(milliseconds: 120),
        );
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );

        final playFuture = service.playTechnicalTestPose();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(
          service.playbackState.value.status,
          SignAvatarPlaybackStatus.playing,
        );
        expect(
          service.playbackState.value.activeToken?.gloss,
          'TECHNICAL_TEST_POSE (Not ISL)',
        );

        await service.pause();
        expect(
          service.playbackState.value.status,
          SignAvatarPlaybackStatus.paused,
        );

        await service.resume();
        expect(
          service.playbackState.value.status,
          SignAvatarPlaybackStatus.playing,
        );

        await playFuture;
        expect(
          service.playbackState.value.status,
          SignAvatarPlaybackStatus.completed,
        );

        await service.stop();
        expect(
          service.playbackState.value.status,
          SignAvatarPlaybackStatus.idle,
        );
        await service.dispose();
      },
    );

    testWidgets(
      'surfaces unavailable fallback without substituting cuboid fixture',
      (tester) async {
        final transport = MockAvatarStageTransport();
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: _LargeGlbTestAssetBundle(omitRealisticGlb: true),
          allowTemporaryFixtureFallback: false,
        );
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );

        await expectLater(
          service.preloadAssets(),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        expect(
          service.playbackState.value.status,
          SignAvatarPlaybackStatus.error,
        );
        expect(service.playbackState.value.isUnavailable, isTrue);
        expect(
          service.playbackState.value.errorMessage,
          contains(HumanoidAvatarAssets.realisticAvatarPath),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: service,
                  sourceText: 'Namaste',
                  rendererAvailable: false,
                  onRetry: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Source text: Namaste'), findsOneWidget);
        expect(
          find.textContaining(HumanoidAvatarAssets.realisticAvatarPath),
          findsOneWidget,
        );
        expect(find.text('Retry'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await service.dispose();
      },
    );
  });

  group('Flutter Web HtmlElementView registration & mounting regression', () {
    testWidgets(
      'rebuilds SignAvatarViewContract on viewRevision and waits for iframe onLoad before sending commands',
      (tester) async {
        final transport = _DeferredIframeTransport();
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: _LargeGlbTestAssetBundle(),
          allowTemporaryFixtureFallback: false,
        );
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: service,
                  sourceText: 'Hello',
                ),
              ),
            ),
          ),
        );

        // Before preloadAssets registers the view, placeholder is shown.
        expect(
          find.byKey(const ValueKey<String>('deferred-iframe-view')),
          findsNothing,
        );

        final preloadFuture = service.preloadAssets();
        await tester.pump();

        // viewRevision must trigger rebuild immediately while mountStage awaits onLoad.
        expect(transport.registered, isTrue);
        expect(
          find.byKey(const ValueKey<String>('deferred-iframe-view')),
          findsOneWidget,
        );
        // Zero commands may be sent before iframeLoaded completes.
        expect(transport.sentCommands, isEmpty);

        // Complete simulated iframe onLoad -> chunked upload + init proceed in order.
        transport.iframeLoaded.complete();
        await preloadFuture;
        await tester.pumpAndSettle();

        expect(adapter.isReady, isTrue);
        expect(transport.timeline.first, 'registerView');
        expect(transport.timeline[1], 'iframeLoaded');
        expect(transport.timeline[2], 'cmd:avatarChunkStart');
        expect(
          transport.sentCommands.last.type,
          AvatarStageCommandType.init,
        );
        expect(
          transport.sentCommands.last.payload['useUploadedAvatar'],
          isTrue,
        );
        expect(
          find.byKey(const ValueKey<String>('deferred-iframe-view')),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await service.dispose();
        expect(transport.disposed, isTrue);
      },
    );

    testWidgets(
      'surfaces fallback cleanly when iframe mount fails',
      (tester) async {
        final transport = _DeferredIframeTransport(failMount: true);
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: _LargeGlbTestAssetBundle(),
          allowTemporaryFixtureFallback: false,
        );
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );

        await expectLater(
          service.preloadAssets(),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        expect(
          service.playbackState.value.status,
          SignAvatarPlaybackStatus.error,
        );
        expect(service.playbackState.value.isUnavailable, isTrue);
        expect(transport.sentCommands, isEmpty);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: service,
                  sourceText: 'Help',
                  onRetry: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('ISL · Fallback'), findsOneWidget);
        expect(find.textContaining('iframe mount failure'), findsOneWidget);
        expect(find.text('Source text: Help'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await service.dispose();
      },
    );

    test('disposing mid-mount exits cleanly without throwing', () async {
      final transport = _DeferredIframeTransport();
      final adapter = WebViewAvatarRendererAdapter(
        transport: transport,
        assetBundle: _LargeGlbTestAssetBundle(),
        allowTemporaryFixtureFallback: false,
      );

      final initFuture = adapter.initialize(
        avatarAssetPath: HumanoidAvatarAssets.realisticAvatarPath,
        defaultPose: HumanoidAvatarAssets.neutralPoseClip(),
      );
      final initExpectation = expectLater(
        initFuture,
        throwsA(isA<SignCommunicationServiceException>()),
      );
      await Future<void>.delayed(Duration.zero);
      await adapter.dispose();
      await initExpectation;
      expect(transport.disposed, isTrue);
      expect(transport.sentCommands, isEmpty);
    });

    test(
      'unsupported transport skips loading avatar assets entirely',
      () async {
        final transport = _DeferredIframeTransport(supported: false);
        final bundle = _CountingAssetBundle();
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: bundle,
          allowTemporaryFixtureFallback: false,
        );

        await expectLater(
          adapter.initialize(
            avatarAssetPath: HumanoidAvatarAssets.realisticAvatarPath,
            defaultPose: HumanoidAvatarAssets.neutralPoseClip(),
          ),
          throwsA(
            isA<SignCommunicationServiceException>().having(
              (e) => e.isUnavailable,
              'isUnavailable',
              isTrue,
            ),
          ),
        );
        expect(bundle.loadCalls, 0);
        await adapter.dispose();
      },
    );
  });
}
