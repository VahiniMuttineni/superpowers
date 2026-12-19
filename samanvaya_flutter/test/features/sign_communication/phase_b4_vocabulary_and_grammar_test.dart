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
    'Phase B4 registers GOOD_NIGHT draft, keeps HOW_ARE_YOU deferred, and preserves verifiedCount == 0',
    () {
      final service = BundledTextToSignService.unavailable();
      final library = IslGestureLibrary.fromTextToSignService(service);

      expect(PendingReviewDrafts.all.map((d) => d.gloss), [
        'HELLO',
        'THANK_YOU',
        'GOOD_MORNING',
        'GOOD_NIGHT',
      ]);
      expect(PendingReviewDrafts.lookup('how are you'), isNull);
      expect(library.verifiedCount, 0);
      expect(library.pendingReviewCount, 4);

      final gn = PendingReviewDrafts.goodNight;
      expect(gn.isSignerValidated, isFalse);
      expect(gn.license, 'CC BY 4.0');
      expect(
        gn.sourceMovSha256,
        '86d79242f11822364ab1aad193831a484bc396027c7044534d1a40d270ab3568',
      );
      expect(gn.attribution, contains('MVI_0002.MOV'));
      expect(gn.reviewBannerLabel, 'Pending ISL Review – Not Validated');

      final clip = gn.buildClip();
      expect(clip.id, 'GOOD_NIGHT');
      expect(clip.isWordTranslation, isFalse);
      expect(clip.stages, hasLength(23));
      expect(clip.stageDurationsMs, hasLength(23));
      expect(clip.stageDurationsMs!.last, 420);
      expect(clip.referencedBones, hasLength(37));

      final greetings = library.entriesForCategory(
        IslGestureCategory.greetings,
      );
      final howAreYou = greetings.firstWhere((e) => e.gloss == 'HOW_ARE_YOU');
      expect(
        howAreYou.animationAssetStatus,
        AnimationAssetStatus.missingAsset,
      );
      expect(howAreYou.isVerifiedIsl, isFalse);
    },
  );

  test(
    'Multi-word phrase sequencing keeps GOOD_NIGHT intact and HOW_ARE_YOU honest unsupported',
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

      // Punctuated multi-word draft keeps GOOD_NIGHT as a single phrase chunk.
      await controller.convertAndPlay('good night!');
      expect(
        controller.lastResult!.tokens.every((t) => !t.isSupported),
        isTrue,
      );
      expect(controller.playbackTokens.map((t) => t.gloss), ['GOOD_NIGHT']);
      expect(adapter.playedClipIds, ['GOOD_NIGHT']);

      // Rejected candidate HOW_ARE_YOU remains honest unsupported fallback.
      adapter.playedClipIds.clear();
      await controller.convertAndPlay('how are you?');
      expect(controller.hasActivePendingDraft, isFalse);
      expect(
        controller.lastResult!.tokens.every((t) => !t.isSupported),
        isTrue,
      );
      expect(
        controller.playbackState.status,
        SignAvatarPlaybackStatus.unsupportedFallback,
      );
      expect(controller.playbackState.progress, 0.0);
      expect(adapter.playedClipIds, isEmpty);

      // Combined phrase sequence plays all 4 drafts without splitting phrases.
      adapter.playedClipIds.clear();
      await controller.convertAndPlay(
        'hello thank you good morning good night',
      );
      expect(
        controller.playbackTokens.map((t) => t.gloss),
        ['HELLO', 'THANK_YOU', 'GOOD_MORNING', 'GOOD_NIGHT'],
      );
      expect(
        adapter.playedClipIds,
        ['HELLO', 'THANK_YOU', 'GOOD_MORNING', 'GOOD_NIGHT'],
      );
      expect(
        controller.tokenResolutions.every((r) => !r.isVerifiedPlayableIsl),
        isTrue,
      );
    },
  );

  testWidgets(
    'TextToSignPanel displays GOOD_NIGHT Pending Review attribution and HOW_ARE_YOU unsupported state',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final adapter = MockAvatarRendererAdapter();
      final avatar = KeyframedSignAvatarService(
        rendererAdapter: adapter,
        preloadedDefaultPose: HumanoidAvatarAssets.neutralPoseClip(),
        unsupportedHoldDuration: Duration.zero,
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

      await controller.convertAndPlay('good night');
      await tester.pumpAndSettle();
      expect(find.text('Pending ISL Review – Not Validated'), findsWidgets);
      expect(find.textContaining('MVI_0002.MOV'), findsOneWidget);
      expect(find.textContaining('Draft Preview: GOOD_NIGHT'), findsOneWidget);
      expect(find.text('Verified ISL Animation'), findsNothing);

      await controller.convertAndPlay('how are you');
      await tester.pumpAndSettle();
      expect(find.text('0 animated / 3 requested'), findsOneWidget);
      expect(find.text('State: Text Fallback'), findsOneWidget);
      expect(find.text('Verified ISL Animation'), findsNothing);

      controller.dispose();
      await avatar.dispose();
    },
  );
}
