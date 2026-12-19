// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/models/isl_gesture_definition.dart';
import 'package:samanvaya/features/sign_communication/models/sign_avatar_playback_state.dart';
import 'package:samanvaya/features/sign_communication/providers/text_to_sign_controller.dart';
import 'package:samanvaya/features/sign_communication/services/bundled_text_to_sign_service.dart';
import 'package:samanvaya/features/sign_communication/services/humanoid_avatar_config.dart';
import 'package:samanvaya/features/sign_communication/services/isl_gesture_library.dart';
import 'package:samanvaya/features/sign_communication/services/keyframed_sign_avatar_service.dart';
import 'package:samanvaya/features/sign_communication/services/mock_avatar_renderer_adapter.dart';
import 'package:samanvaya/features/sign_communication/services/pending_review_drafts.dart';
import 'package:samanvaya/features/sign_communication/widgets/text_to_sign_panel.dart';

void main() {
  test(
    'HELLO draft stays strictly separate from production validation',
    () {
      final service = BundledTextToSignService.unavailable();
      final result = service.convert('hello');
      expect(result.tokens, hasLength(1));
      expect(result.tokens.single.gloss, 'HELLO');
      expect(result.tokens.single.isSupported, isFalse);
      expect(result.tokens.single.assetPath, isNull);
      expect(result.unsupportedWords, contains('hello'));

      final draft = PendingReviewDrafts.lookup('hello');
      expect(draft, isNotNull);
      expect(draft!.isSignerValidated, isFalse);
      expect(draft.reviewBannerLabel, 'Pending ISL Review – Not Validated');
      expect(draft.sourceName, 'AI4Bharat INCLUDE (CC BY 4.0)');

      final resolution = IslGestureLibrary.resolveToken(
        result.tokens.single,
        isMockMode: false,
        usesFingerspellingFallback: false,
        isClipPackExcluded: true,
        sourceWord: 'hello',
      );
      expect(resolution.isVerifiedPlayableIsl, isFalse);
      expect(
        resolution.validationStatus,
        IslValidationStatus.pendingReview,
      );
      expect(
        resolution.summaryStatus,
        IslGestureValidationStatus.pendingReviewDraft,
      );

      final library = IslGestureLibrary.fromTextToSignService(service);
      expect(library.verifiedCount, 0);
      expect(library.pendingReviewCount, 4);
    },
  );

  test(
    'HELLO draft clip has 37 bones, 26 stages, and ends at NEUTRAL_SIGNING_READY',
    () {
      final clip = PendingReviewDrafts.hello.buildClip();
      expect(clip.id, 'HELLO');
      expect(clip.isWordTranslation, isFalse);
      expect(clip.stages, hasLength(26));
      expect(clip.stageDurationsMs, hasLength(26));
      expect(clip.referencedBones, hasLength(37));
      expect(clip.stageDurationsMs!.last, 420);
      final neckEnd = clip.stages.last.firstWhere(
        (s) => s.bone == 'mixamorigNeck',
      );
      expect(neckEnd.targetQuat, isNotNull);
      expect(neckEnd.targetQuat![0], closeTo(0.04, 0.005));
    },
  );

  test(
    'KeyframedSignAvatarService plays opt-in HELLO draft with pause/resume/speed',
    () async {
      final adapter = MockAvatarRendererAdapter();
      final avatar = KeyframedSignAvatarService(
        rendererAdapter: adapter,
        preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
      );
      final controller = TextToSignController(
        textToSignService: BundledTextToSignService.unavailable(),
        signAvatarService: avatar,
      );

      await controller.initialize();
      await controller.setPlaybackSpeed(0.75);
      expect(controller.playbackSpeed, 0.75);

      await controller.convertAndPlay('hello');
      expect(controller.hasActivePendingDraft, isTrue);
      expect(controller.lastResult!.tokens.single.isSupported, isFalse);
      expect(adapter.playedClipIds, contains('HELLO'));
      expect(
        controller.playbackState.status,
        SignAvatarPlaybackStatus.completed,
      );
      expect(
        controller.playbackState.errorMessage,
        contains('Pending ISL Review – Not Validated'),
      );

      // Default call without pendingReviewClips still treats HELLO as unsupported!
      await avatar.playSequence(controller.lastResult!.tokens);
      expect(
        avatar.playbackState.value.status,
        SignAvatarPlaybackStatus.unsupportedFallback,
      );

      controller.dispose();
      await avatar.dispose();
    },
  );

  testWidgets(
    'TextToSignPanel displays Pending ISL Review label and CC BY 4.0 attribution',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final adapter = MockAvatarRendererAdapter();
      final avatar = KeyframedSignAvatarService(
        rendererAdapter: adapter,
        preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
      );
      final controller = TextToSignController(
        textToSignService: BundledTextToSignService.unavailable(),
        signAvatarService: avatar,
      );
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TextToSignPanel(controller: controller)),
        ),
      );
      await controller.convertAndPlay('hello');
      await tester.pumpAndSettle();

      expect(find.text('Pending ISL Review – Not Validated'), findsWidgets);
      expect(find.textContaining('AI4Bharat INCLUDE'), findsWidgets);
      expect(find.textContaining('CC BY 4.0'), findsWidgets);
      expect(find.text('Verified ISL Animation'), findsNothing);
      expect(find.textContaining('Draft Preview: HELLO'), findsOneWidget);

      controller.dispose();
      await avatar.dispose();
    },
  );
}
