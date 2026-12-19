import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/flutter_tts_speech_coordinator.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';

class _FakeTtsEngine implements TtsEngineAdapter {
  VoidCallback? startHandler;
  VoidCallback? completionHandler;
  VoidCallback? cancelHandler;
  void Function(Object? message)? errorHandler;

  final List<String> ops = <String>[];
  final List<String> spokenTexts = <String>[];
  int activeOps = 0;
  int maxConcurrentOps = 0;

  Object? languageError;
  Object? speakError;
  dynamic speakResult = 1;
  Completer<void>? languageGate;
  Completer<void>? speakGate;

  Future<T> _track<T>(String label, Future<T> Function() action) async {
    ops.add(label);
    activeOps++;
    if (activeOps > maxConcurrentOps) {
      maxConcurrentOps = activeOps;
    }
    try {
      return await action();
    } finally {
      activeOps--;
    }
  }

  @override
  void setStartHandler(VoidCallback handler) => startHandler = handler;

  @override
  void setCompletionHandler(VoidCallback handler) =>
      completionHandler = handler;

  @override
  void setCancelHandler(VoidCallback handler) => cancelHandler = handler;

  @override
  void setErrorHandler(void Function(Object? message) handler) =>
      errorHandler = handler;

  @override
  Future<void> awaitSpeakCompletion(bool awaitCompletion) =>
      _track('awaitSpeakCompletion($awaitCompletion)', () async {});

  @override
  Future<void> setLanguage(String locale) => _track(
    'setLanguage($locale)',
    () async {
      final gate = languageGate;
      if (gate != null) {
        await gate.future;
      }
      final err = languageError;
      if (err != null) throw err;
    },
  );

  @override
  Future<void> setSpeechRate(double rate) =>
      _track('setSpeechRate($rate)', () async {});

  @override
  Future<void> setPitch(double pitch) =>
      _track('setPitch($pitch)', () async {});

  @override
  Future<dynamic> speak(String text) => _track(
    'speak($text)',
    () async {
      final err = speakError;
      if (err != null) throw err;
      spokenTexts.add(text);
      final gate = speakGate;
      if (gate != null) {
        await gate.future;
      }
      return speakResult;
    },
  );

  @override
  Future<void> stop() => _track('stop', () async {});
}

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  group('FlutterTtsSpeechCoordinator', () {
    test('ignores empty/whitespace text without touching engine', () async {
      final engine = _FakeTtsEngine();
      final coordinator = FlutterTtsSpeechCoordinator(engine: engine);
      addTearDown(coordinator.dispose);

      final outcome = await coordinator.speak(
        const SpeechRequest(
          owner: SpeechOwner.aacCommunication,
          text: '   ',
          priority: SpeechPriority.explicit,
        ),
      );
      expect(outcome, SpeechOutcome.skippedEmpty);
      expect(engine.ops, isEmpty);
      expect(coordinator.state.value.isSpeaking, isFalse);
    });

    test(
      'serializes engine operations, applies locale/rate/pitch, and completes',
      () async {
        final engine = _FakeTtsEngine();
        final coordinator = FlutterTtsSpeechCoordinator(
          engine: engine,
          defaultLocale: 'en',
        );
        addTearDown(coordinator.dispose);

        final future = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'I need water, please.',
            priority: SpeechPriority.explicit,
            locale: 'en-IN',
            speechRate: 1.5, // clamped to 1.0
            pitch: 0.2, // clamped to 0.5
          ),
        );
        await _flush();

        expect(coordinator.state.value.isSpeaking, isTrue);
        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.aacCommunication,
        );
        expect(coordinator.state.value.activeLocale, 'en-IN');
        expect(engine.maxConcurrentOps, 1);
        expect(engine.ops, [
          'awaitSpeakCompletion(false)',
          'setLanguage(en-IN)',
          'setSpeechRate(1.0)',
          'setPitch(0.5)',
          'speak(I need water, please.)',
        ]);

        engine.completionHandler!();
        expect(await future, SpeechOutcome.completed);
        expect(coordinator.state.value, SpeechPlaybackState.idle);

        // Second call with same locale/rate/pitch skips redundant setters.
        final second = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Thank you.',
            priority: SpeechPriority.explicit,
            locale: 'en-IN',
            speechRate: 1.0,
            pitch: 0.5,
          ),
        );
        await _flush();
        expect(engine.ops.last, 'speak(Thank you.)');
        engine.completionHandler!();
        expect(await second, SpeechOutcome.completed);
      },
    );

    test(
      'explicit AAC speech preempts automatic alert, and automatic alert '
      'never interrupts explicit speech',
      () async {
        final engine = _FakeTtsEngine();
        final coordinator = FlutterTtsSpeechCoordinator(engine: engine);
        addTearDown(coordinator.dispose);

        final autoFuture = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'Chair ahead',
            priority: SpeechPriority.automatic,
          ),
        );
        await _flush();

        // Explicit speech preempts automatic announcement.
        final explicitFuture = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Please help me.',
            priority: SpeechPriority.explicit,
          ),
        );
        expect(await autoFuture, SpeechOutcome.cancelled);
        await _flush();

        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.aacCommunication,
        );
        expect(
          coordinator.state.value.activePriority,
          SpeechPriority.explicit,
        );
        expect(engine.ops, contains('stop'));

        // Even interrupt: true automatic alert cannot preempt explicit speech.
        final blockedAuto = await coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'Person nearby',
            priority: SpeechPriority.automatic,
            interrupt: true,
          ),
        );
        expect(blockedAuto, SpeechOutcome.skippedBusy);
        expect(
          coordinator.state.value.activeText,
          'Please help me.',
        );

        engine.completionHandler!();
        expect(await explicitFuture, SpeechOutcome.completed);
      },
    );

    test(
      'prevents overlapping automatic speech unless interrupt is true',
      () async {
        final engine = _FakeTtsEngine();
        final coordinator = FlutterTtsSpeechCoordinator(engine: engine);
        addTearDown(coordinator.dispose);

        final first = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'Table left',
          ),
        );
        await _flush();

        final nonInterrupt = await coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.environmental,
            text: 'Heat advisory',
            interrupt: false,
          ),
        );
        expect(nonInterrupt, SpeechOutcome.skippedBusy);

        final urgent = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'Obstacle near',
            interrupt: true,
          ),
        );
        expect(await first, SpeechOutcome.cancelled);
        await _flush();
        expect(coordinator.state.value.activeText, 'Obstacle near');

        engine.completionHandler!();
        expect(await urgent, SpeechOutcome.completed);
      },
    );

    test(
      'supports owner-scoped stop, module switching, and stopAll',
      () async {
        final engine = _FakeTtsEngine();
        final coordinator = FlutterTtsSpeechCoordinator(engine: engine);
        addTearDown(coordinator.dispose);

        final first = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.signCommunication,
            text: 'Hello',
            priority: SpeechPriority.explicit,
          ),
        );
        await _flush();

        // Wrong owner cannot stop active speech.
        await coordinator.stopForOwner(SpeechOwner.blindAssistance);
        expect(coordinator.state.value.isSpeaking, isTrue);

        // Staying on active owner keeps playback alive.
        await coordinator.onActiveModuleChanged(SpeechOwner.signCommunication);
        expect(coordinator.state.value.isSpeaking, isTrue);

        // Switching module cancels active playback.
        await coordinator.onActiveModuleChanged(SpeechOwner.environmental);
        expect(await first, SpeechOutcome.cancelled);
        expect(coordinator.state.value.isSpeaking, isFalse);

        // Matching owner stops its own playback once active.
        await coordinator.onActiveModuleChanged(SpeechOwner.blindAssistance);
        final second = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'Door right',
          ),
        );
        await _flush();
        await coordinator.stopForOwner(SpeechOwner.blindAssistance);
        expect(await second, SpeechOutcome.cancelled);

        // stopAll cancels regardless of owner.
        final third = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Water',
            priority: SpeechPriority.explicit,
          ),
        );
        await _flush();
        await coordinator.stopAll();
        expect(await third, SpeechOutcome.cancelled);
      },
    );

    test(
      'ignores stale completion/cancel/error callbacks after preemption',
      () async {
        final engine = _FakeTtsEngine();
        final coordinator = FlutterTtsSpeechCoordinator(engine: engine);
        addTearDown(coordinator.dispose);

        final first = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'First',
          ),
        );
        await _flush();

        // Capture gate so the second utterance has not yet invoked engine.speak
        // when stale callbacks from the first utterance arrive.
        final gate = Completer<void>();
        engine.speakGate = gate;

        final second = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Second',
            priority: SpeechPriority.explicit,
          ),
        );
        expect(await first, SpeechOutcome.cancelled);

        // Stale callbacks fire while second request is queued / stopping.
        engine.completionHandler!();
        engine.cancelHandler!();
        engine.errorHandler!('late error from first utterance');
        await _flush();

        expect(coordinator.state.value.isSpeaking, isTrue);
        expect(coordinator.state.value.activeText, 'Second');
        expect(coordinator.state.value.lastError, isNull);

        gate.complete();
        await _flush();
        engine.completionHandler!();
        expect(await second, SpeechOutcome.completed);
      },
    );

    test(
      'handles locale failure, speak errors, return code 0, and errorHandler '
      'gracefully',
      () async {
        final engine = _FakeTtsEngine()
          ..languageError = Exception('locale unsupported');
        final coordinator = FlutterTtsSpeechCoordinator(engine: engine);
        addTearDown(coordinator.dispose);

        // Locale failure warns in lastError yet still speaks with default voice.
        final withWarning = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Hello',
            priority: SpeechPriority.explicit,
            locale: 'xx-YY',
          ),
        );
        await _flush();
        expect(coordinator.state.value.isSpeaking, isTrue);
        expect(coordinator.state.value.lastError, contains('xx-YY'));
        engine.completionHandler!();
        expect(await withWarning, SpeechOutcome.completed);

        // speak() throwing returns unavailable cleanly.
        engine.speakError = Exception('no plugin');
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.aacCommunication,
              text: 'Test error',
              priority: SpeechPriority.explicit,
            ),
          ),
          SpeechOutcome.unavailable,
        );
        expect(coordinator.state.value.isSpeaking, isFalse);
        expect(coordinator.state.value.lastError, isNotNull);

        // speak() returning 0 returns unavailable cleanly.
        engine
          ..speakError = null
          ..speakResult = 0;
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.aacCommunication,
              text: 'Declined',
              priority: SpeechPriority.explicit,
            ),
          ),
          SpeechOutcome.unavailable,
        );

        // Async errorHandler completes active utterance as unavailable.
        engine.speakResult = 1;
        final errFuture = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Async error',
            priority: SpeechPriority.explicit,
          ),
        );
        await _flush();
        engine.errorHandler!('synth failed');
        expect(await errFuture, SpeechOutcome.unavailable);
        expect(coordinator.state.value.isSpeaking, isFalse);
        expect(coordinator.state.value.lastError, contains('synth failed'));
      },
    );

    test(
      'blocks delayed automatic announcements from inactive modules after '
      'navigation while allowing active module, system, and explicit speech',
      () async {
        final engine = _FakeTtsEngine();
        final coordinator = FlutterTtsSpeechCoordinator(engine: engine);
        addTearDown(coordinator.dispose);

        await coordinator.onActiveModuleChanged(SpeechOwner.environmental);

        // Delayed automatic alert from Blind Assistance must be rejected.
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.blindAssistance,
              text: 'Delayed chair ahead',
              priority: SpeechPriority.automatic,
              interrupt: true,
            ),
          ),
          SpeechOutcome.skippedInactiveModule,
        );
        expect(engine.spokenTexts, isEmpty);

        // Active module's own automatic alert is allowed.
        final envAlert = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.environmental,
            text: 'Heat advisory',
            priority: SpeechPriority.automatic,
          ),
        );
        await _flush();
        engine.completionHandler!();
        expect(await envAlert, SpeechOutcome.completed);

        // Leaving all speech modules blocks automatic feature alerts.
        await coordinator.onActiveModuleChanged(null);
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.environmental,
              text: 'Delayed weather alert',
              priority: SpeechPriority.automatic,
            ),
          ),
          SpeechOutcome.skippedInactiveModule,
        );

        // System automatic prompt and direct explicit speech remain allowed.
        final sysAlert = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.system,
            text: 'Offline mode active',
            priority: SpeechPriority.automatic,
          ),
        );
        await _flush();
        engine.completionHandler!();
        expect(await sysAlert, SpeechOutcome.completed);

        final explicitAac = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Help please',
            priority: SpeechPriority.explicit,
          ),
        );
        await _flush();
        engine.completionHandler!();
        expect(await explicitAac, SpeechOutcome.completed);
      },
    );

    test(
      'dispose during pending setLanguage and pending speak is safe and '
      'never invokes speak after disposal',
      () async {
        final langGate = Completer<void>();
        final engine = _FakeTtsEngine()..languageGate = langGate;
        final coordinator = FlutterTtsSpeechCoordinator(engine: engine);

        final pending = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Private phrase',
            priority: SpeechPriority.explicit,
          ),
        );
        await _flush();
        // Verify activeText is ephemeral and never exposed via default toString.
        expect(
          coordinator.state.value.toString(),
          isNot(contains('Private phrase')),
        );

        // Dispose while setLanguage() is still pending.
        coordinator.dispose();
        coordinator.dispose(); // idempotent
        await coordinator.stopForOwner(SpeechOwner.aacCommunication);
        await coordinator.stopAll();
        await coordinator.onActiveModuleChanged(null);
        expect(await pending, SpeechOutcome.cancelled);

        langGate.complete();
        await _flush();
        expect(engine.spokenTexts, isEmpty);
        expect(engine.ops, contains('stop'));

        // Also verify dispose while engine.speak() itself is pending.
        final speakGate = Completer<void>();
        final engine2 = _FakeTtsEngine()..speakGate = speakGate;
        final coordinator2 = FlutterTtsSpeechCoordinator(engine: engine2);
        final pendingSpeak = coordinator2.speak(
          const SpeechRequest(
            owner: SpeechOwner.signCommunication,
            text: 'Hello',
            priority: SpeechPriority.explicit,
          ),
        );
        await _flush();
        coordinator2.dispose();
        expect(await pendingSpeak, SpeechOutcome.cancelled);
        speakGate.complete();
        await _flush();
        expect(engine2.ops, contains('stop'));
      },
    );

    test(
      'documents flutter_tts ID-less callback behavior after replacement '
      'utterance starts speaking',
      () async {
        final engine = _FakeTtsEngine();
        final coordinator = FlutterTtsSpeechCoordinator(engine: engine);
        addTearDown(coordinator.dispose);

        final first = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'First',
          ),
        );
        await _flush();

        // Preempt before replacement starts: late callbacks during stop/setup
        // are completely ignored (verified in previous test). Once
        // engine.speak('Second') starts, flutter_tts 4.2.5 provides no
        // utterance ID in onComplete/onCancel/onError, so any callback fired
        // from that point onward is attributed to the active utterance.
        final second = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Second',
            priority: SpeechPriority.explicit,
          ),
        );
        expect(await first, SpeechOutcome.cancelled);
        await _flush();

        engine.completionHandler!();
        expect(await second, SpeechOutcome.completed);
      },
    );

    test(
      'dispose cancels active playback, stops engine, and rejects future calls',
      () async {
        final engine = _FakeTtsEngine();
        final coordinator = FlutterTtsSpeechCoordinator(engine: engine);

        final active = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Goodbye',
            priority: SpeechPriority.explicit,
          ),
        );
        await _flush();

        coordinator.dispose();
        expect(await active, SpeechOutcome.cancelled);
        await _flush();
        expect(engine.ops, contains('stop'));

        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.aacCommunication,
              text: 'After dispose',
              priority: SpeechPriority.explicit,
            ),
          ),
          SpeechOutcome.cancelled,
        );
      },
    );
  });

  group('MockSpeechCoordinator', () {
    test(
      'mirrors priority, owner stop, module switch, and unavailable rules',
      () async {
        final coordinator = MockSpeechCoordinator(manualCompletion: true);
        addTearDown(coordinator.dispose);

        final auto = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'Chair ahead',
          ),
        );
        final explicit = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'I need help',
            priority: SpeechPriority.explicit,
          ),
        );
        expect(await auto, SpeechOutcome.cancelled);

        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.blindAssistance,
              text: 'Blocked',
              interrupt: true,
            ),
          ),
          SpeechOutcome.skippedBusy,
        );

        await coordinator.stopForOwner(SpeechOwner.blindAssistance);
        expect(coordinator.state.value.isSpeaking, isTrue);

        await coordinator.onActiveModuleChanged(SpeechOwner.environmental);
        expect(await explicit, SpeechOutcome.cancelled);

        // Inactive module's delayed automatic alert is blocked.
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.blindAssistance,
              text: 'Delayed alert',
              priority: SpeechPriority.automatic,
              interrupt: true,
            ),
          ),
          SpeechOutcome.skippedInactiveModule,
        );

        coordinator.simulateUnavailable = true;
        expect(
          await coordinator.speak(
            const SpeechRequest(
              owner: SpeechOwner.aacCommunication,
              text: 'Unavailable test',
              priority: SpeechPriority.explicit,
            ),
          ),
          SpeechOutcome.unavailable,
        );
      },
    );
  });
}
