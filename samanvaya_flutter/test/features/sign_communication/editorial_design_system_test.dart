// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';
import 'package:samanvaya/features/sign_communication/widgets/text_to_sign_panel.dart';

void main() {
  group('SignEditorialPalette & SignEditorialTheme', () {
    test(
      'exposes global green and white colors in standard light mode',
      () {
        final palette = SignEditorialPalette.resolve();

        expect(palette.background, const Color(0xFFF7F4EA));
        expect(palette.secondaryBackground, const Color(0xFFE4ECE5));
        expect(palette.textPrimary, const Color(0xFF20382C));
        expect(palette.textSecondary, const Color(0xFF486153));
        expect(palette.buttonPrimary, const Color(0xFF224234));
        expect(palette.cardBackground, const Color(0xFFFFFFFF));
        expect(palette.border, const Color(0xFFD4DED4));
        expect(palette.accent, const Color(0xFF52765E));
        expect(palette.successAccent, const Color(0xFF2E6B47));
        expect(palette.borderWidth, 1.0);
      },
    );

    test(
      'preserves WCAG high-contrast #000000/#FFFFFF override and reduced motion',
      () {
        final lightHc = SignEditorialPalette.resolve(
          config: const SignCommunicationConfig(
            highContrast: true,
            reduceMotion: true,
            simplifiedLayout: true,
          ),
          brightness: Brightness.light,
        );
        expect(lightHc.background, const Color(0xFFFFFFFF));
        expect(lightHc.cardBackground, const Color(0xFFFFFFFF));
        expect(lightHc.textPrimary, const Color(0xFF000000));
        expect(lightHc.border, const Color(0xFF000000));
        expect(lightHc.borderWidth, 2.0);
        expect(lightHc.minTouchTarget, 54.0);
        expect(lightHc.animationDuration, Duration.zero);

        final darkHc = SignEditorialPalette.resolve(
          config: const SignCommunicationConfig(highContrast: true),
          brightness: Brightness.dark,
        );
        expect(darkHc.background, const Color(0xFF000000));
        expect(darkHc.textPrimary, const Color(0xFFFFFFFF));
        expect(darkHc.border, const Color(0xFFFFFFFF));
      },
    );

    test(
      'uses calmer transitions in sensoryFriendlyMode and disables splash on reduceMotion',
      () {
        final sensory = SignEditorialPalette.resolve(
          config: const SignCommunicationConfig(sensoryFriendlyMode: true),
        );
        expect(sensory.animationDuration, const Duration(milliseconds: 140));

        final theme = SignEditorialTheme.build(
          config: const SignCommunicationConfig(reduceMotion: true),
        );
        expect(theme.splashFactory, NoSplash.splashFactory);
        expect(theme.scaffoldBackgroundColor, const Color(0xFFF7F4EA));
      },
    );
  });

  group('Editorial SignCommunicationScreen UI redesign', () {
    testWidgets(
      'applies warm ivory Tripmind scaffold and respects simplifiedLayout',
      (tester) async {
        final config = ValueNotifier<SignCommunicationConfig>(
          const SignCommunicationConfig(),
        );
        addTearDown(config.dispose);

        await tester.pumpWidget(
          MaterialApp(home: SignCommunicationScreen(configListenable: config)),
        );
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, const Color(0xFFF7F4EA));
        expect(find.text('SESSION BRIEF'), findsNothing);
        expect(find.text('Ephemeral · Not Saved'), findsOneWidget);
        expect(
          find.text('Your captions will appear here when you start listening.'),
          findsOneWidget,
        );

        // Switching to simplifiedLayout hides non-essential metadata badges.
        config.value = const SignCommunicationConfig(simplifiedLayout: true);
        await tester.pumpAndSettle();

        expect(find.text('SESSION BRIEF'), findsNothing);
        expect(find.text('Ephemeral · Not Saved'), findsNothing);
        expect(find.text('Start Listening'), findsOneWidget);
      },
    );

    testWidgets(
      'renders all three modes across mobile, tablet, and desktop without overflow at textScale 1.5',
      (tester) async {
        final viewports = <Size>[
          const Size(360, 780),
          const Size(720, 1024),
          const Size(1280, 900),
        ];

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1.0;

        for (final size in viewports) {
          final stt = MockSpeechToTextService(
            stepDelay: Duration.zero,
            sampleScript: const [(text: 'Namaste', isFinal: true)],
          );
          final tts = MockCommunicationTtsService();
          final recognition = MockSignRecognitionService(
            stepDelay: Duration.zero,
          );
          final avatar = MockSignAvatarService(
            stepDurationOverride: Duration.zero,
          );

          tester.view.physicalSize = size;
          await tester.pumpWidget(
            MaterialApp(
              home: SignCommunicationScreen(
                speechToTextService: stt,
                ttsService: tts,
                signRecognitionService: recognition,
                signAvatarService: avatar,
                config: const SignCommunicationConfig(textScale: 1.5),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Sign-to-Speech'), findsNothing);
          await tester.tap(find.text('Start Listening'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final signInput = find.descendant(
            of: find.byType(TextToSignPanel),
            matching: find.byType(TextField),
          );
          await tester.ensureVisible(signInput);
          await tester.enterText(signInput, 'Hello appointment');
          await tester.ensureVisible(find.text('Translate to Sign'));
          await tester.tap(find.text('Translate to Sign'));
          await tester.pumpAndSettle();
          expect(find.text('GESTURE LIBRARY'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
          stt.dispose();
          tts.dispose();
          await recognition.dispose();
          await avatar.dispose();
        }
      },
    );

    testWidgets(
      'renders dark mode cleanly for both editorial and high-contrast variants',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: const SignCommunicationScreen(
              config: SignCommunicationConfig(highContrast: false),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final darkScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(darkScaffold.backgroundColor, const Color(0xFF101A15));
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: const SignCommunicationScreen(
              config: SignCommunicationConfig(highContrast: true),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final hcDarkScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(hcDarkScaffold.backgroundColor, const Color(0xFF000000));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
