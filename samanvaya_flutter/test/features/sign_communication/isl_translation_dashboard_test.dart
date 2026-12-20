import 'dart:convert';
import 'dart:io';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';
import 'package:samanvaya/features/sign_communication/widgets/text_to_sign_panel.dart';

class _DashboardAssetBundle extends CachingAssetBundle {
  static final Map<String, String> _syntheticClips = {
    'assets/sign_animations/default_pose.json': jsonEncode({
      'id': 'DEFAULT_POSE',
      'category': 'default_pose',
      'durationMs': 400,
      'stages': [
        [
          {
            'bone': 'mixamorigLeftArm',
            'property': 'rotation',
            'axis': 'x',
            'targetRadians': 0.0,
            'direction': '+',
          },
        ],
      ],
    }),
    'assets/sign_animations/words/HOME.json': jsonEncode({
      'gloss': 'HOME',
      'category': 'word',
      'durationMs': 600,
      'stages': [
        [
          {
            'bone': 'mixamorigLeftArm',
            'property': 'rotation',
            'axis': 'x',
            'targetRadians': -0.5,
            'direction': '-',
          },
        ],
      ],
    }),
  };

  @override
  Future<ByteData> load(String key) async {
    final synthetic = _syntheticClips[key];
    if (synthetic != null) {
      return ByteData.sublistView(utf8.encode(synthetic));
    }
    final direct = File(key);
    final file = direct.existsSync() ? direct : File('samanvaya_flutter/$key');
    if (!file.existsSync()) {
      throw FlutterError('Asset not found: $key');
    }
    return ByteData.sublistView(file.readAsBytesSync());
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final data = await load(key);
    return utf8.decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }
}

void main() {
  group('TextToSignController replay & ephemeral recent history', () {
    test(
      'tracks capped deduplicated session history and replays last sequence',
      () async {
        final avatar = MockSignAvatarService(
          stepDurationOverride: Duration.zero,
        );
        final controller = TextToSignController(
          textToSignService: const MockTextToSignService(),
          signAvatarService: avatar,
        );

        await controller.convertAndPlay('Namaste');
        await controller.convertAndPlay('Water');
        await controller.convertAndPlay('Namaste'); // deduplicated to top
        await controller.convertAndPlay('Help');
        await controller.convertAndPlay('Doctor');
        await controller.convertAndPlay('Pain');
        await controller.convertAndPlay('Sorry'); // 6th distinct entry -> cap 5

        expect(controller.recentSequences.length, 5);
        expect(controller.recentSequences.first.sourceText, 'Sorry');
        expect(controller.canReplay, isTrue);

        final observedStatuses = <SignAvatarPlaybackStatus>[];
        avatar.playbackState.addListener(() {
          observedStatuses.add(avatar.playbackState.value.status);
        });
        await controller.replayLast();
        expect(
          observedStatuses,
          containsAllInOrder([
            SignAvatarPlaybackStatus.playing,
            SignAvatarPlaybackStatus.completed,
          ]),
        );
        expect(controller.playbackTokens.single.gloss, 'SORRY');

        controller.clearRecentSequences();
        expect(controller.recentSequences, isEmpty);

        controller.dispose();
        await avatar.dispose();
      },
    );
  });

  group('ISL Translation Dashboard UI', () {
    testWidgets(
      'renders empty, loading, playing, structured sign cards, replay, recent translations, and error states',
      (tester) async {
        final avatar = MockSignAvatarService(
          stepDurationOverride: const Duration(milliseconds: 80),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: SignCommunicationScreen(
              initialMode: SignCommunicationMode.textToSign,
              signAvatarService: avatar,
              textToSignService: const MockTextToSignService(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Empty state before any translation.
        expect(find.text('No Active Translation Yet'), findsOneWidget);
        expect(find.text('Translate to Sign'), findsOneWidget);
        expect(find.text('Recent Translations'), findsOneWidget);

        // Enter sentence and translate via prominent Translate to Sign CTA.
        final signInput = find.descendant(
          of: find.byType(TextToSignPanel),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(signInput);
        await tester.enterText(signInput, 'Namaste help');
        await tester.pump();
        await tester.ensureVisible(find.text('Translate to Sign'));
        await tester.tap(find.text('Translate to Sign'));
        await tester.pump();

        // Entered sentence card, structured word cards, active sign highlight, progress & playback controls.
        expect(find.text('ENTERED SENTENCE'), findsOneWidget);
        expect(find.text('Namaste help'), findsWidgets);
        expect(find.text('01'), findsOneWidget);
        expect(find.text('02'), findsOneWidget);
        expect(find.text('NAMASTE'), findsOneWidget);
        expect(find.text('HELP'), findsOneWidget);
        expect(find.text('Playing Now'), findsOneWidget);
        expect(find.text('Active Gloss: NAMASTE'), findsOneWidget);
        expect(find.text('1 / 2 · 50%'), findsOneWidget);
        expect(find.text('Pause'), findsOneWidget);
        expect(find.text('Replay'), findsOneWidget);
        expect(find.text('Stop'), findsOneWidget);

        // Pause & Resume controls.
        await tester.ensureVisible(find.text('Pause'));
        await tester.tap(find.text('Pause'));
        await tester.pump();
        expect(find.text('Paused'), findsOneWidget);
        expect(find.text('Resume'), findsOneWidget);

        await tester.tap(find.text('Resume'));
        await tester.pump();
        expect(find.text('Signing'), findsOneWidget);

        // Finish sequence -> Completed + Recent Translations entry + Clear History + Replay.
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        expect(find.text('Completed'), findsOneWidget);
        expect(find.text('"Namaste help"'), findsOneWidget);

        // Replay from Recent Translations works cleanly.
        await tester.ensureVisible(find.text('"Namaste help"'));
        await tester.tap(find.text('"Namaste help"'));
        await tester.pump();
        expect(find.text('Signing'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();

        // Error state when avatar asset loading fails.
        final failingAvatar = MockSignAvatarService(simulateLoadError: true);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SignAvatarViewContract(
                  avatarService: failingAvatar,
                  canReplay: true,
                  onReplay: () {},
                  onRetry: () {},
                ),
              ),
            ),
          ),
        );
        await expectLater(
          failingAvatar.preloadAssets(),
          throwsA(isA<SignCommunicationServiceException>()),
        );
        await tester.pump();
        expect(find.text('Playback Error'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await avatar.dispose();
        await failingAvatar.dispose();
      },
    );

    testWidgets(
      'preserves live animated renderer view inside prominent SignAvatarViewContract dashboard card',
      (tester) async {
        final bundle = _DashboardAssetBundle();
        final transport = MockAvatarStageTransport(provideFakeWidget: true);
        final adapter = WebViewAvatarRendererAdapter(
          transport: transport,
          assetBundle: bundle,
        );
        final service = KeyframedSignAvatarService(
          rendererAdapter: adapter,
          animationLoader: IslAnimationLoader(bundle: bundle),
          interSignPause: Duration.zero,
        );
        final controller = TextToSignController(
          textToSignService: BundledTextToSignService(
            wordEntries: const [
              BundledIslWordEntry(
                gloss: 'HOME',
                assetPath: 'assets/sign_animations/words/HOME.json',
                durationMs: 40,
                triggers: ['home'],
                isSignerValidated: true,
              ),
            ],
            isAnimationPackAvailable: true,
          ),
          signAvatarService: service,
        );

        await tester.runAsync(() => controller.initialize());

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) => SignAvatarViewContract(
                    avatarService: service,
                    sourceText: controller.lastResult?.sourceText,
                    canReplay: controller.canReplay,
                    onReplay: controller.replayLast,
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.runAsync(() => controller.convertAndPlay('Home'));
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('mock-avatar-stage-view')),
          findsOneWidget,
        );
        expect(find.text('Active Gloss: HOME'), findsOneWidget);
        expect(find.text('Replay'), findsOneWidget);
        expect(find.text('Source text: Home'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        controller.dispose();
        await service.dispose();
      },
    );
  });
}
