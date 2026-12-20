// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/models/assistance_profile.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/features/sign_communication/screens/sign_communication_screen.dart';
import 'package:samanvaya/features/sign_communication/services/mock_sign_avatar_service.dart';
import 'package:samanvaya/features/sign_communication/services/mock_speech_to_text_service.dart';
import 'package:samanvaya/features/sign_communication/widgets/sign_avatar_view_contract.dart';
import 'package:samanvaya/navigation/app_shell.dart';

void main() {
  const mobileWidths = <double>[320, 360, 390, 412, 430, 600];

  group('Android icons-only mobile bottom navigation', () {
    for (final profile in AssistanceProfile.values) {
      testWidgets(
        '${profile.title} shows icons-only bottom nav with semantic labels on mobile',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final deps = AppDependencies.mock(
            speechCoordinator: MockSpeechCoordinator(),
          );
          addTearDown(deps.dispose);
          final mockAvatar = MockSignAvatarService();
          addTearDown(mockAvatar.dispose);
          final mockStt = MockSpeechToTextService();
          addTearDown(mockStt.dispose);

          await tester.pumpWidget(
            SamanvayaHomeShell(
              dependencies: deps,
              activeProfile: profile,
              onSwitchProfile: () {},
              blindAssistanceBuilder: (_) =>
                  const Center(child: Text('VISUAL')),
              liveCaptionsBuilder: (_) => SignCommunicationScreen(
                workspaceMode: SignWorkspaceMode.liveCaptionsOnly,
                speechToTextService: mockStt,
              ),
              textToSignBuilder: (_) => SignCommunicationScreen(
                workspaceMode: SignWorkspaceMode.textToSignOnly,
                signAvatarService: mockAvatar,
              ),
              quickPhrasesBuilder: (_) => const Center(child: Text('AAC')),
            ),
          );
          await tester.pumpAndSettle();

          final bottomNav = find.byKey(const Key('shell_mobile_bottom_nav'));
          final header = find.byKey(const Key('shell_mobile_header'));
          expect(header, findsOneWidget);
          expect(bottomNav, findsOneWidget);

          // Compact header contains brand + Switch Profile + Account icons.
          expect(
            find.descendant(of: header, matching: find.text('SAMANVAYA')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('shell_switch_profile_button')),
            findsOneWidget,
          );
          expect(find.byKey(const Key('shell_profile_button')), findsOneWidget);

          // Zero visible text labels in mobile bottom bar.
          expect(
            find.descendant(of: bottomNav, matching: find.byType(Text)),
            findsNothing,
          );

          // Exact icon count & semantic/tooltip labels retained for TalkBack.
          final expectedCount = profile.visibleTabIndices.length;
          expect(
            find.descendant(of: bottomNav, matching: find.byType(Tooltip)),
            findsNWidgets(expectedCount),
          );
          for (final tabIdx in profile.visibleTabIndices) {
            expect(
              find.descendant(
                of: bottomNav,
                matching: find.byTooltip(profile.navTooltipForTab(tabIdx)),
              ),
              findsOneWidget,
            );
          }

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('desktop/tablet (>= 720dp) retains labeled top navigation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final deps = AppDependencies.mock(
        speechCoordinator: MockSpeechCoordinator(),
      );
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        SamanvayaHomeShell(
          dependencies: deps,
          activeProfile: AssistanceProfile.hearing,
          onSwitchProfile: () {},
          liveCaptionsBuilder: (_) => const Center(child: Text('CAPTIONS')),
          textToSignBuilder: (_) => const Center(child: Text('TTS')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shell_top_nav_bar')), findsOneWidget);
      expect(find.byKey(const Key('shell_mobile_bottom_nav')), findsNothing);
      expect(find.text('Live Captions'), findsOneWidget);
      expect(find.text('Text-to-Sign'), findsOneWidget);
      expect(find.text('Visual Navigation'), findsOneWidget);
      expect(find.text('Accessibility'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Android Text-to-Sign responsive widths & text scale', () {
    for (final width in mobileWidths) {
      testWidgets('renders cleanly without overflow at ${width.toInt()}dp', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final deps = AppDependencies.mock(
          speechCoordinator: MockSpeechCoordinator(),
        );
        addTearDown(deps.dispose);
        final mockAvatar = MockSignAvatarService();
        addTearDown(mockAvatar.dispose);

        await tester.pumpWidget(
          SamanvayaHomeShell(
            dependencies: deps,
            activeProfile: AssistanceProfile.speech,
            onSwitchProfile: () {},
            quickPhrasesBuilder: (_) => const Center(child: Text('AAC')),
            textToSignBuilder: (_) => SignCommunicationScreen(
              workspaceMode: SignWorkspaceMode.textToSignOnly,
              signAvatarService: mockAvatar,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Text-to-Sign'));
        await tester.pumpAndSettle();

        expect(find.text('Translate to Sign'), findsOneWidget);
        expect(find.text('Clear'), findsOneWidget);
        expect(find.byType(SignAvatarViewContract), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('stacks Translate & Clear cleanly at large text scale (1.6x)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final deps = AppDependencies.mock(
        speechCoordinator: MockSpeechCoordinator(),
      );
      addTearDown(deps.dispose);
      await deps.preferencesService.update(
        deps.preferencesService.state.value.current.copyWith(textScale: 1.6),
      );
      final mockAvatar = MockSignAvatarService();
      addTearDown(mockAvatar.dispose);

      await tester.pumpWidget(
        SamanvayaHomeShell(
          dependencies: deps,
          activeProfile: AssistanceProfile.speech,
          onSwitchProfile: () {},
          quickPhrasesBuilder: (_) => const Center(child: Text('AAC')),
          textToSignBuilder: (_) => SignCommunicationScreen(
            workspaceMode: SignWorkspaceMode.textToSignOnly,
            signAvatarService: mockAvatar,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Text-to-Sign'));
      await tester.pumpAndSettle();

      expect(find.text('Translate to Sign'), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
