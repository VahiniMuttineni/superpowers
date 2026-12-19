import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
}
