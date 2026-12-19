import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

class _InMemoryBundle extends AssetBundle {
  _InMemoryBundle(this._assets);

  final Map<String, String> _assets;

  @override
  Future<ByteData> load(String key) async {
    final content = _assets[key];
    if (content == null) {
      throw FlutterError('Asset not found: $key');
    }
    final bytes = utf8.encode(content);
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final content = _assets[key];
    if (content == null) {
      throw FlutterError('Asset not found: $key');
    }
    return content;
  }

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async {
    return parser(await loadString(key));
  }
}

Set<String> _extractGlbNodeNames(String glbPath) {
  final bytes = File(glbPath).readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  final jsonLength = data.getUint32(12, Endian.little);
  final jsonBytes = bytes.sublist(20, 20 + jsonLength);
  final gltf = jsonDecode(utf8.decode(jsonBytes)) as Map<String, dynamic>;
  final nodes = gltf['nodes'] as List<dynamic>;
  return {
    for (final node in nodes)
      if ((node as Map<String, dynamic>)['name'] is String)
        node['name'] as String,
  };
}

void main() {
  group('RetargetQuaternion math', () {
    test('fromEulerXyz and toEulerXyz round-trip arbitrary angles', () {
      const rx = 0.42;
      const ry = -0.35;
      const rz = 0.78;
      final q = RetargetQuaternion.fromEulerXyz(rx, ry, rz);
      final euler = q.toEulerXyz();
      expect(euler.x, closeTo(rx, 1e-6));
      expect(euler.y, closeTo(ry, 1e-6));
      expect(euler.z, closeTo(rz, 1e-6));
    });

    test('fromUnitVectors aligns orthogonal and opposite directions', () {
      final q90 = RetargetQuaternion.fromUnitVectors(
        const RetargetVec3(1, 0, 0),
        const RetargetVec3(0, 1, 0),
      );
      final rotated90 = q90.rotate(const RetargetVec3(1, 0, 0));
      expect(rotated90.x, closeTo(0, 1e-6));
      expect(rotated90.y, closeTo(1, 1e-6));
      expect(rotated90.z, closeTo(0, 1e-6));

      final q180 = RetargetQuaternion.fromUnitVectors(
        const RetargetVec3(1, 0, 0),
        const RetargetVec3(-1, 0, 0),
      );
      final rotated180 = q180.rotate(const RetargetVec3(1, 0, 0));
      expect(rotated180.x, closeTo(-1, 1e-6));
      expect(rotated180.y, closeTo(0, 1e-6));
      expect(rotated180.z, closeTo(0, 1e-6));
    });

    test('slerp interpolates smoothly along shortest arc', () {
      const q0 = RetargetQuaternion.identity;
      final q1 = RetargetQuaternion.fromEulerXyz(0, 0, math.pi / 2);
      final mid = q0.slerp(q1, 0.5);
      expect(mid.angleTo(q0), closeTo(math.pi / 4, 1e-5));
      expect(mid.angleTo(q1), closeTo(math.pi / 4, 1e-5));
      expect(q0.slerp(q1, 0.0).angleTo(q0), closeTo(0, 1e-6));
      expect(q0.slerp(q1, 1.0).angleTo(q1), closeTo(0, 1e-6));
    });
  });

  group('QuaternionRetargeter Mixamo -> office_man CC0', () {
    test('captures measured bind-direction deltas accurately', () {
      final map = QuaternionRetargeter.mixamoToOfficeManCc0;
      expect(map['mixamorigLeftArm']!.angleDeltaDegrees, closeTo(0.0, 0.1));
      expect(map['mixamorigRightArm']!.angleDeltaDegrees, closeTo(0.0, 0.1));
      expect(map['mixamorigLeftForeArm']!.angleDeltaDegrees, closeTo(0.0, 0.1));
      expect(
        map['mixamorigRightForeArm']!.angleDeltaDegrees,
        closeTo(0.0, 0.1),
      );
      expect(
        map['mixamorigRightHand']!.angleDeltaDegrees,
        inInclusiveRange(5.0, 9.5),
      );
      expect(
        map['mixamorigRightHandIndex1']!.angleDeltaDegrees,
        inInclusiveRange(12.0, 16.0),
      );
      expect(
        map['mixamorigRightHandThumb1']!.angleDeltaDegrees,
        inInclusiveRange(22.0, 26.5),
      );
    });

    test(
      'passes zero-delta arm rotations through unchanged and transforms palm',
      () {
        final armOut = QuaternionRetargeter.retargetMixamoEulerToOfficeMan(
          'mixamorigRightArm',
          0.2,
          0.4,
          -0.8,
        );
        expect(armOut.x, closeTo(0.2, 1e-6));
        expect(armOut.y, closeTo(0.4, 1e-6));
        expect(armOut.z, closeTo(-0.8, 1e-6));

        final thumbOut = QuaternionRetargeter.retargetMixamoEulerToOfficeMan(
          'mixamorigRightHandThumb1',
          0.0,
          -0.5,
          0.4,
        );
        final qSrc = RetargetQuaternion.fromEulerXyz(0.0, -0.5, 0.4);
        final qDst = RetargetQuaternion.fromEulerXyz(
          thumbOut.x,
          thumbOut.y,
          thumbOut.z,
        );
        expect(qDst.angleTo(qSrc), greaterThan(0.05));
      },
    );
  });

  group('Six-stage right-arm TECHNICAL_TEST_POSE', () {
    test('covers arm, elbow, wrist, fingers, and neutral return cleanly', () {
      final clip = HumanoidAvatarAssets.technicalTestPoseClip();
      expect(clip.id, 'TECHNICAL_TEST_POSE');
      expect(clip.isWordTranslation, isFalse);
      expect(clip.durationMs, 3600);
      // Neutral baseline + 5 active transition stages = 6-stage sequence.
      expect(clip.stages.length, 5);

      final stage0Bones = clip.stages[0].map((s) => s.bone).toSet();
      final stage1Bones = clip.stages[1].map((s) => s.bone).toSet();
      final stage2Bones = clip.stages[2].map((s) => s.bone).toSet();
      final stage3Bones = clip.stages[3].map((s) => s.bone).toSet();
      final stage4Bones = clip.stages[4].map((s) => s.bone).toSet();

      expect(stage0Bones, contains('mixamorigRightArm'));
      expect(stage0Bones.any((b) => b.contains('Left')), isFalse);
      expect(stage1Bones, contains('mixamorigRightForeArm'));
      expect(stage2Bones, equals({'mixamorigRightHand'}));
      expect(
        stage3Bones,
        containsAll([
          'mixamorigRightHandIndex1',
          'mixamorigRightHandMiddle1',
          'mixamorigRightHandRing1',
          'mixamorigRightHandPinky1',
          'mixamorigRightHandThumb1',
        ]),
      );
      expect(
        stage4Bones,
        containsAll([
          'mixamorigRightArm',
          'mixamorigRightForeArm',
          'mixamorigRightHand',
          'mixamorigRightHandMiddle1',
        ]),
      );

      // Every bone in the test clip resolves against the real CC0 GLB.
      final glbNodes = _extractGlbNodeNames(
        HumanoidAvatarAssets.realisticAvatarPath,
      );
      final validation = const AvatarBoneMapper().validateClipForRig(
        clip,
        glbNodes,
      );
      expect(
        validation.isFullyCompatible,
        isTrue,
        reason: 'Unmapped bones in test clip: ${validation.invalidBones}',
      );
    });
  });

  group('avatar_stage.html diagnostics and sync', () {
    test(
      'embedded HTML constant matches asset byte-for-byte with new runtime hooks',
      () {
        final htmlOnDisk = File(
          HumanoidAvatarAssets.stageHtmlAssetPath,
        ).readAsStringSync();
        expect(AvatarStageHtmlFallback.html, equals(htmlOnDisk));
        expect(htmlOnDisk, contains('slerpQuaternions'));
        expect(htmlOnDisk, contains('clip_no_motion'));
        expect(htmlOnDisk, contains('__samanvayaClipDiagnostics'));
        expect(htmlOnDisk, contains('getDiagnostics'));
        expect(htmlOnDisk, contains('rightThumb1'));
      },
    );
  });

  group('Strict empty-clip rejection, pause control & HELLO honesty', () {
    test(
      'KeyframedSignAvatarService rejects empty animation clips without playing',
      () async {
        final adapter = MockAvatarRendererAdapter();
        final emptyClipJson = jsonEncode({
          'id': 'EMPTY_CLIP',
          'category': 'word',
          'durationMs': 800,
          'isWordTranslation': true,
          'stages': [<List<dynamic>>[]],
        });
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          animationLoader: IslAnimationLoader(
            bundle: _InMemoryBundle({
              'assets/sign_animations/words/EMPTY.json': emptyClipJson,
            }),
          ),
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );
        addTearDown(service.dispose);

        await service.preloadAssets();
        await service.playSequence(const [
          SignToken(
            gloss: 'EMPTY',
            assetPath: 'assets/sign_animations/words/EMPTY.json',
            durationMs: 800,
            isSupported: true,
          ),
        ]);

        final state = service.playbackState.value;
        expect(state.status, SignAvatarPlaybackStatus.error);
        expect(state.isUnavailable, isTrue);
        expect(state.progress, 0.0);
        expect(state.errorMessage, contains('no keyframes'));
        expect(adapter.playedClipIds, isEmpty);
      },
    );

    test(
      'interSignPauseMs clamps to 0..1500 ms across service and controller',
      () async {
        final adapter = MockAvatarRendererAdapter();
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );
        final controller = TextToSignController(
          textToSignService: BundledTextToSignService.unavailable(),
          signAvatarService: service,
        );
        addTearDown(() async {
          controller.dispose();
          await service.dispose();
        });

        expect(controller.interSignPauseMs, 150);
        controller.setInterSignPauseMs(800);
        expect(service.interSignPauseMs, 800);
        expect(controller.interSignPauseMs, 800);

        controller.setInterSignPauseMs(-250);
        expect(service.interSignPauseMs, 0);

        controller.setInterSignPauseMs(4200);
        expect(service.interSignPauseMs, 1500);
      },
    );

    test(
      'unassigned sign (NAMASTE) remains unsupported fallback with 0 animated / 1 requested',
      () async {
        final adapter = MockAvatarRendererAdapter();
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          unsupportedHoldDuration: Duration.zero,
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );
        final controller = TextToSignController(
          textToSignService: BundledTextToSignService.unavailable(),
          signAvatarService: service,
        );
        addTearDown(() async {
          controller.dispose();
          await service.dispose();
        });

        await controller.initialize();
        await controller.convertAndPlay('NAMASTE');

        final state = service.playbackState.value;
        expect(state.status, SignAvatarPlaybackStatus.unsupportedFallback);
        expect(state.progress, 0.0);
        expect(state.isUnavailable, isTrue);
        expect(adapter.playedClipIds, isEmpty);

        // HELLO without opt-in pendingReviewClips stays unsupported too.
        final helloSeq = BundledTextToSignService.unavailable().convert(
          'HELLO',
        );
        expect(helloSeq.tokens.single.isSupported, isFalse);
        await service.playSequence(helloSeq.tokens);
        expect(
          service.playbackState.value.status,
          SignAvatarPlaybackStatus.unsupportedFallback,
        );
      },
    );

    testWidgets(
      'Pause Between Signs slider renders and updates KeyframedSignAvatarService',
      (
        tester,
      ) async {
        final adapter = MockAvatarRendererAdapter();
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );
        addTearDown(service.dispose);
        await service.preloadAssets();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: service,
                  showFullControlBar: true,
                  onSpeedChanged: (_) {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Pause Between Signs'), findsOneWidget);
        expect(find.text('150 ms'), findsOneWidget);

        final pauseSlider = find.byWidgetPredicate(
          (w) => w is Slider && w.max == 1500,
        );
        expect(pauseSlider, findsOneWidget);

        final sliderWidget = tester.widget<Slider>(pauseSlider);
        sliderWidget.onChanged!(800);
        await tester.pump();

        expect(service.interSignPauseMs, 800);
        expect(find.text('800 ms'), findsOneWidget);
      },
    );
  });
}
