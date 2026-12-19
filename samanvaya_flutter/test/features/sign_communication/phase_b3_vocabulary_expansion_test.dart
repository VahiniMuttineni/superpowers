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
    'Phase B3 exposes exactly 3 pending_review drafts and 0 verified ISL',
    () {
      final service = BundledTextToSignService.unavailable();
      final library = IslGestureLibrary.fromTextToSignService(service);

      expect(PendingReviewDrafts.all.map((d) => d.gloss), [
        'HELLO',
        'THANK_YOU',
        'GOOD_MORNING',
        'GOOD_NIGHT',
      ]);
      expect(library.verifiedCount, 0);
      expect(library.pendingReviewCount, 4);

      for (final draft in PendingReviewDrafts.all) {
        expect(draft.isSignerValidated, isFalse);
        expect(draft.license, 'CC BY 4.0');
        expect(draft.sourceName, 'AI4Bharat INCLUDE (CC BY 4.0)');
        expect(draft.reviewBannerLabel, 'Pending ISL Review – Not Validated');
        final clip = draft.buildClip();
        expect(clip.isWordTranslation, isFalse);
        expect(clip.referencedBones, hasLength(37));
        expect(clip.stageDurationsMs!.last, 420);
        final neckEnd = clip.stages.last.firstWhere(
          (s) => s.bone == 'mixamorigNeck',
        );
        expect(neckEnd.targetQuat![0], closeTo(0.04, 0.005));
      }
    },
  );

  test(
    'Multi-word phrase matching collapses thank you & good morning while keeping production unsupported',
    () async {
      final adapter = MockAvatarRendererAdapter();
      final avatar = KeyframedSignAvatarService(
        rendererAdapter: adapter,
        preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        interSignPause: Duration.zero,
        unsupportedHoldDuration: Duration.zero,
      );
      final controller = TextToSignController(
        textToSignService: BundledTextToSignService.unavailable(),
        signAvatarService: avatar,
      );
      addTearDown(() async {
        controller.dispose();
        await avatar.dispose();
      });

      await controller.initialize();
      await controller.convertAndPlay('hello thank you good morning namaste');

      // Production sequence tokens remain strictly unsupported!
      expect(
        controller.lastResult!.tokens.every((t) => !t.isSupported),
        isTrue,
      );
      expect(
        controller.playbackTokens.map((t) => t.gloss),
        ['HELLO', 'THANK_YOU', 'GOOD_MORNING', 'NAMASTE'],
      );
      expect(adapter.playedClipIds, ['HELLO', 'THANK_YOU', 'GOOD_MORNING']);
      expect(
        controller.playbackState.status,
        SignAvatarPlaybackStatus.completed,
      );
      expect(
        controller.playbackState.errorMessage,
        contains('Pending ISL Review – Not Validated'),
      );
      expect(
        controller.playbackState.errorMessage,
        contains('1 word(s) had no clip'),
      );

      // Verify token resolutions keep every word non-verified.
      final res = controller.tokenResolutions;
      expect(res.every((r) => !r.isVerifiedPlayableIsl), isTrue);
      expect(
        res.last.summaryStatus,
        IslGestureValidationStatus.unsupported,
      );
    },
  );

  testWidgets(
    'TextToSignPanel renders THANK_YOU and GOOD_MORNING as Pending ISL Review drafts with CC BY 4.0 attribution',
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

      await controller.convertAndPlay('thank you');
      await tester.pumpAndSettle();
      expect(find.text('Pending ISL Review – Not Validated'), findsWidgets);
      expect(find.textContaining('MVI_9950.MOV'), findsOneWidget);
      expect(find.textContaining('Draft Preview: THANK_YOU'), findsOneWidget);
      expect(find.text('Verified ISL Animation'), findsNothing);

      await controller.convertAndPlay('good morning');
      await tester.pumpAndSettle();
      expect(find.textContaining('MVI_9935.MOV'), findsOneWidget);
      expect(
        find.textContaining('Draft Preview: GOOD_MORNING'),
        findsOneWidget,
      );
      expect(find.text('Verified ISL Animation'), findsNothing);

      controller.dispose();
      await avatar.dispose();
    },
  );
}
