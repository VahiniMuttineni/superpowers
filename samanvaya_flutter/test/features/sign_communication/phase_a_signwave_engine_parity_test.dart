import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

Set<String> _glbNodeNames(String path) {
  final bytes = File(path).readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  final jsonLen = data.getUint32(12, Endian.little);
  final gltf =
      jsonDecode(utf8.decode(bytes.sublist(20, 20 + jsonLen)))
          as Map<String, dynamic>;
  return {
    for (final node in (gltf['nodes'] as List<dynamic>))
      if ((node as Map<String, dynamic>)['name'] is String)
        node['name'] as String,
  };
}

void main() {
  group('Phase A: Upper Body default & original signing-ready stance', () {
    test('defaults cameraViewMode to upperBody across HTML and controller', () {
      final htmlOnDisk = File(
        HumanoidAvatarAssets.stageHtmlAssetPath,
      ).readAsStringSync();
      expect(AvatarStageHtmlFallback.html, equals(htmlOnDisk));
      expect(htmlOnDisk, contains("cameraMode: 'upperBody'"));

      final controller = TextToSignController(
        textToSignService: BundledTextToSignService.unavailable(),
        signAvatarService: MockSignAvatarService(),
      );
      addTearDown(controller.dispose);
      expect(controller.cameraViewMode, 'upperBody');
    });

    test('signing-ready neutral stance resolves cleanly on CC0 rig', () {
      final neutral = HumanoidAvatarAssets.neutralPoseClip();
      expect(neutral.id, 'NEUTRAL_SIGNING_READY');
      expect(neutral.isWordTranslation, isFalse);

      final nodes = _glbNodeNames(HumanoidAvatarAssets.realisticAvatarPath);
      final validation = const AvatarBoneMapper().validateClipForRig(
        neutral,
        nodes,
      );
      expect(validation.isFullyCompatible, isTrue);
      expect(validation.invalidBones, isEmpty);

      // Verify stage 4 of TECHNICAL_TEST_POSE returns right arm/forearm to neutral.
      final demo = HumanoidAvatarAssets.technicalTestPoseClip();
      final returnSteps = demo.stages.last;
      final rightArmZ = returnSteps.firstWhere(
        (s) => s.bone == 'mixamorigRightArm' && s.axis == IslBoneAxis.z,
      );
      final rightForeY = returnSteps.firstWhere(
        (s) => s.bone == 'mixamorigRightForeArm' && s.axis == IslBoneAxis.y,
      );
      expect(rightArmZ.targetRadians, closeTo(1.18, 1e-6));
      expect(rightForeY.targetRadians, closeTo(1.50, 1e-6));
    });
  });

  group('Phase A: Punctuation safety & skipped punctuation reporting', () {
    test('extracts skipped punctuation and never throws on symbols only', () {
      final svc = BundledTextToSignService.unavailable();

      expect(
        BundledTextToSignService.extractSkippedPunctuation(
          'shall we be friends ?!',
        ),
        equals(['?', '!']),
      );

      final punctOnly = svc.convert('?! ... ---');
      expect(punctOnly.tokens, isEmpty);
      expect(punctOnly.unsupportedWords, isEmpty);

      final phrase = svc.convert('shall we be friends ?');
      expect(
        phrase.tokens.map((t) => t.gloss),
        equals(['SHALL', 'WE', 'BE', 'FRIENDS']),
      );

      final fb = svc.buildFingerspellingFallback('hello?!');
      expect(fb.unsupportedCharacters, isNot(contains('?')));
      expect(fb.unsupportedCharacters, isNot(contains('!')));
      expect(fb.tokens.map((t) => t.gloss), equals(['H', 'E', 'L', 'L', 'O']));
    });
  });

  group('Phase A: Live processed-text ticker & explicit queue progress', () {
    testWidgets(
      'renders active chip, queue progress, and skipped punctuation safely',
      (tester) async {
        final adapter = MockAvatarRendererAdapter();
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        );
        addTearDown(service.dispose);
        await service.preloadAssets();

        const tokens = [
          SignToken(
            gloss: 'NAMASTE',
            assetPath: null,
            durationMs: 1200,
            isSupported: false,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: service,
                  showFullControlBar: true,
                  onCameraViewChanged: (_) {},
                  queueTokens: tokens,
                  skippedPunctuation: const ['?'],
                ),
              ),
            ),
          ),
        );

        expect(find.text('PROCESSED TEXT QUEUE'), findsOneWidget);
        expect(find.text('Fallback: NAMASTE'), findsOneWidget);
        expect(find.text('Upper Body'), findsOneWidget);
        expect(find.text('Full Body'), findsOneWidget);
        expect(find.text('Hands'), findsOneWidget);
        expect(find.text('Punctuation skipped safely: ?'), findsOneWidget);
      },
    );
  });
}
