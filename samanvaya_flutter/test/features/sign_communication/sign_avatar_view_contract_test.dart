// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

void main() {
  group('SignAvatarViewContract', () {
    testWidgets(
      'renders idle placeholder, active sign, and unsupported fallback',
      (tester) async {
        final avatarService = MockSignAvatarService(
          stepDurationOverride: const Duration(milliseconds: 60),
        );
        final unsupportedCallbacks = <SignToken>[];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: avatarService,
                  reduceMotion: true,
                  highContrast: true,
                  onUnsupportedToken: unsupportedCallbacks.add,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Ready'), findsOneWidget);
        expect(find.text('Reduced Motion'), findsOneWidget);
        expect(find.byType(AnimatedScale), findsNothing);

        final playFuture = avatarService.playSequence(const [
          SignToken(
            gloss: 'NAMASTE',
            assetPath: 'assets/sign_animations/isl_namaste.glb',
            durationMs: 1400,
            isSupported: true,
          ),
          SignToken(
            gloss: 'SCHEDULE',
            assetPath: null,
            durationMs: 1200,
            isSupported: false,
          ),
        ]);

        await tester.pump();
        expect(find.text('Signing'), findsOneWidget);
        expect(find.text('Active Gloss: NAMASTE'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 70));
        expect(find.text('Text Fallback'), findsOneWidget);
        expect(find.text('Unsupported ISL gesture: SCHEDULE'), findsOneWidget);
        expect(find.text('Active Gloss: SCHEDULE'), findsNothing);
        expect(
          find.textContaining(
            'No licensed, validated ISL animation is available for "SCHEDULE"',
          ),
          findsOneWidget,
        );
        expect(unsupportedCallbacks.map((t) => t.gloss), ['SCHEDULE']);

        await tester.pump(const Duration(milliseconds: 70));
        await playFuture;
        await tester.pump();
        expect(find.text('Completed'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await avatarService.dispose();
      },
    );

    testWidgets('renders error state and triggers onRetry callback', (
      tester,
    ) async {
      final avatarService = MockSignAvatarService(simulateLoadError: true);
      var retried = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SignAvatarViewContract(
              avatarService: avatarService,
              onRetry: () => retried = true,
            ),
          ),
        ),
      );

      await expectLater(
        avatarService.preloadAssets(),
        throwsA(isA<SignCommunicationServiceException>()),
      );
      await tester.pump();

      expect(find.text('Playback Error'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await avatarService.dispose();
    });
  });
}
