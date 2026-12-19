import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/mock_preferences_service.dart';
import 'package:samanvaya/core/services/mock_quick_phrase_service.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/core/services/quick_phrase_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/accessibility/providers/quick_phrases_controller.dart';
import 'package:samanvaya/features/accessibility/services/aac_speech_service.dart';

void main() {
  group('QuickPhrasesController', () {
    test(
      'loads starter phrases using integer IDs and filters by category',
      () async {
        final quickPhrases = MockQuickPhraseService();
        final prefs = MockPreferencesService();
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
        });

        await controller.load();
        expect(controller.state.isSuccess, isTrue);
        expect(controller.phrases.length, 6);
        expect(controller.phrases.first.id, isA<int>());

        await controller.selectCategory('urgent');
        expect(controller.selectedCategory, 'urgent');
        expect(controller.phrases.single.label, 'Urgent');

        await controller.selectCategory(null);
        expect(controller.phrases.length, 6);
      },
    );

    test(
      'supports add, update, toggleFavorite, and delete with int IDs',
      () async {
        final quickPhrases = MockQuickPhraseService(
          seedPhrases: const <QuickPhraseItem>[],
        );
        final prefs = MockPreferencesService();
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
        });

        await controller.load();
        expect(controller.phrases, isEmpty);

        final added = await controller.addPhrase(
          const QuickPhraseDraft(
            label: 'Seat',
            phraseText: 'May I please have a seat?',
            category: 'needs',
          ),
        );
        expect(added, isTrue);
        final id = controller.phrases.single.id;
        expect(id, isA<int>());

        final updated = await controller.updatePhrase(
          id,
          const QuickPhraseDraft(
            label: 'Window seat',
            phraseText: 'Could I sit near the window?',
            category: 'needs',
          ),
        );
        expect(updated, isTrue);
        expect(controller.phrases.single.label, 'Window seat');

        await controller.toggleFavorite(controller.phrases.single);
        expect(controller.phrases.single.isFavorite, isTrue);

        final deleted = await controller.deletePhrase(id);
        expect(deleted, isTrue);
        expect(controller.phrases, isEmpty);
      },
    );

    test('speaks explicitly even when audioAlertsEnabled is false', () async {
      final quickPhrases = MockQuickPhraseService();
      final prefs = MockPreferencesService(
        initialDraft: const UserPreferencesDraft(
          audioAlertsEnabled: false,
          hapticAlertsEnabled: false,
          visualAlertsEnabled: false,
          voiceLocale: 'en-IN',
        ),
      );
      final speech = MockAacSpeechService(autoComplete: false);
      final controller = QuickPhrasesController(
        quickPhraseService: quickPhrases,
        preferencesService: prefs,
        speechService: speech,
      );
      addTearDown(() {
        controller.dispose();
        speech.dispose();
        prefs.dispose();
        quickPhrases.dispose();
      });

      await controller.load();
      final first = controller.phrases.first;

      await controller.speakPhrase(first);
      expect(prefs.state.value.current.audioAlertsEnabled, isFalse);
      expect(speech.spokenTexts, <String>[first.phraseText]);
      expect(speech.spokenLocales, <String?>['en-IN']);
      expect(controller.speakingPhraseId, first.id);
      expect(controller.speechStatus, AacSpeechStatus.speaking);

      // Deleting the active speaking phrase stops speech cleanly.
      await controller.deletePhrase(first.id);
      expect(speech.stopCallCount, greaterThanOrEqualTo(1));
      expect(controller.speakingPhraseId, isNull);
    });

    test(
      'surfaces validation, not-found, and 100-phrase limit errors',
      () async {
        final seed = List<QuickPhraseItem>.generate(
          100,
          (i) => QuickPhraseItem(
            id: i + 1,
            label: 'P$i',
            phraseText: 'Phrase $i',
          ),
        );
        final quickPhrases = MockQuickPhraseService(seedPhrases: seed);
        final prefs = MockPreferencesService();
        final speech = MockAacSpeechService(simulateUnavailable: true);
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
        });

        await controller.load();
        expect(
          await controller.addPhrase(
            const QuickPhraseDraft(label: 'Overflow', phraseText: 'Too many'),
          ),
          isFalse,
        );
        expect(controller.state.errorMessage, contains('100'));
        expect(controller.phrases.length, 100);

        expect(await controller.deletePhrase(9999), isFalse);
        expect(controller.state.errorMessage, contains('#9999'));

        await controller.speakPhrase(controller.phrases.first);
        expect(controller.speechNotice, contains('unavailable'));
      },
    );

    test(
      'speaks through shared coordinator when audioAlertsEnabled is false',
      () async {
        final coordinator = MockSpeechCoordinator(manualCompletion: true);
        final quickPhrases = MockQuickPhraseService();
        final prefs = MockPreferencesService(
          initialDraft: const UserPreferencesDraft(
            audioAlertsEnabled: false,
            voiceLocale: 'en-IN',
          ),
        );
        final speech = CoordinatorAacSpeechService(coordinator: coordinator);
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
          coordinator.dispose();
        });

        await controller.load();
        final phrase = controller.phrases.first;

        final speakFuture = controller.speakPhrase(phrase);
        expect(prefs.state.value.current.audioAlertsEnabled, isFalse);
        expect(coordinator.state.value.isSpeaking, isTrue);
        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.aacCommunication,
        );
        expect(coordinator.state.value.activePriority, SpeechPriority.explicit);

        // Cancel via shared coordinator and confirm notice surfaces cleanly.
        await coordinator.stopForOwner(SpeechOwner.aacCommunication);
        await speakFuture;
        expect(controller.speechNotice, contains('stopped'));
        expect(controller.speakingPhraseId, isNull);
      },
    );

    test(
      'speaks through shared coordinator when audioAlertsEnabled is false',
      () async {
        final coordinator = MockSpeechCoordinator(manualCompletion: true);
        final quickPhrases = MockQuickPhraseService();
        final prefs = MockPreferencesService(
          initialDraft: const UserPreferencesDraft(
            audioAlertsEnabled: false,
            voiceLocale: 'en-IN',
          ),
        );
        final speech = CoordinatorAacSpeechService(coordinator: coordinator);
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
          coordinator.dispose();
        });

        await controller.load();
        final phrase = controller.phrases.first;

        final speakFuture = controller.speakPhrase(phrase);
        expect(prefs.state.value.current.audioAlertsEnabled, isFalse);
        expect(coordinator.state.value.isSpeaking, isTrue);
        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.aacCommunication,
        );
        expect(coordinator.state.value.activePriority, SpeechPriority.explicit);

        // Cancel via shared coordinator and confirm notice surfaces cleanly.
        await coordinator.stopForOwner(SpeechOwner.aacCommunication);
        await speakFuture;
        expect(controller.speechNotice, contains('stopped'));
        expect(controller.speakingPhraseId, isNull);
      },
    );

    test(
      'clearData removes previous account phrases immediately and on error',
      () async {
        final quickPhrases = _ControlledQuickPhraseService();
        final prefs = MockPreferencesService();
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
        });

        quickPhrases.setPhrases(const <QuickPhraseItem>[
          QuickPhraseItem(
            id: 1,
            label: 'Private Account Phrase',
            phraseText: 'Account A secret text',
            category: 'general',
            locale: 'en',
            sortOrder: 0,
            isFavorite: false,
            isSynced: true,
          ),
        ]);
        await controller.load();
        expect(controller.phrases.single.label, 'Private Account Phrase');

        final failingReload = Completer<void>();
        quickPhrases.nextLoadFuture = failingReload.future;

        final reloadFuture = controller.load(clearData: true);
        // Immediately cleared while reloading (never shown during transition).
        expect(controller.state.isLoading, isTrue);
        expect(controller.state.data, isNull);
        expect(controller.phrases, isEmpty);

        // Even when the post-switch reload fails, prior data is not restored.
        failingReload.completeError(Exception('Network unavailable'));
        await reloadFuture;

        expect(controller.state.isError, isTrue);
        expect(controller.state.data, isNull);
        expect(controller.phrases, isEmpty);
      },
    );

    test(
      'delayed load completion or failure cannot overwrite newer auth state',
      () async {
        final quickPhrases = _ControlledQuickPhraseService();
        final prefs = MockPreferencesService();
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
        });

        // Start a slow load for Account A.
        final accountALoad = Completer<void>();
        quickPhrases.nextLoadFuture = accountALoad.future;
        final firstFuture = controller.load(clearData: true);

        // Auth switches to guest/Account B and finishes quickly.
        final accountBLoad = Completer<void>();
        quickPhrases.nextLoadFuture = accountBLoad.future;
        final secondFuture = controller.load(clearData: true);

        quickPhrases.setPhrases(const <QuickPhraseItem>[
          QuickPhraseItem(
            id: 2,
            label: 'Guest Phrase',
            phraseText: 'Local guest text',
            category: 'general',
            locale: 'en',
            sortOrder: 0,
            isFavorite: false,
            isSynced: false,
          ),
        ]);
        accountBLoad.complete();
        await secondFuture;

        expect(controller.state.isSuccess, isTrue);
        expect(controller.phrases.single.label, 'Guest Phrase');

        // Track notifications so a stale completion cannot emit or overwrite.
        var notifyCountAfterB = 0;
        void listener() => notifyCountAfterB++;
        controller.addListener(listener);
        addTearDown(() => controller.removeListener(listener));

        // Stale Account A request later resolves (without changing active user
        // notifier, matching ServerpodQuickPhraseService's sessionEpoch guard).
        accountALoad.complete();
        await firstFuture;

        expect(notifyCountAfterB, 0);
        expect(controller.state.isSuccess, isTrue);
        expect(controller.phrases.single.label, 'Guest Phrase');

        // Repeat with a delayed Account A failure after Account B succeeded.
        final staleFailure = Completer<void>();
        quickPhrases.nextLoadFuture = staleFailure.future;
        final thirdFuture = controller.load(clearData: true);

        final freshSuccess = Completer<void>();
        quickPhrases.nextLoadFuture = freshSuccess.future;
        final fourthFuture = controller.load(clearData: true);
        quickPhrases.setPhrases(const <QuickPhraseItem>[
          QuickPhraseItem(
            id: 3,
            label: 'Fresh Account',
            phraseText: 'Fresh text',
            category: 'general',
            locale: 'en',
            sortOrder: 0,
            isFavorite: false,
            isSynced: true,
          ),
        ]);
        freshSuccess.complete();
        await fourthFuture;

        final notifyCountBeforeStaleError = notifyCountAfterB;
        staleFailure.completeError(Exception('Stale timeout'));
        await thirdFuture;

        expect(notifyCountAfterB, notifyCountBeforeStaleError);
        expect(controller.state.isSuccess, isTrue);
        expect(controller.phrases.single.label, 'Fresh Account');
      },
    );

    test(
      'in-flight mutation superseded by clearData reload cannot mutate state',
      () async {
        final quickPhrases = _ControlledQuickPhraseService();
        final prefs = MockPreferencesService();
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
        });

        await controller.load();

        final slowAdd = Completer<QuickPhraseItem>();
        quickPhrases.nextAddFuture = slowAdd.future;
        final addFuture = controller.addPhrase(
          const QuickPhraseDraft(
            label: 'Stale Mutation',
            phraseText: 'From prior session',
            category: 'general',
          ),
        );

        // Auth switch clears data and finishes loading an empty guest board.
        quickPhrases.setPhrases(const <QuickPhraseItem>[]);
        await controller.load(clearData: true);
        expect(controller.state.isSuccess, isTrue);
        expect(controller.phrases, isEmpty);

        // Prior session's mutation fails late — must not show error or data.
        slowAdd.completeError(Exception('Prior session network error'));
        final ok = await addFuture;
        expect(ok, isFalse);
        expect(controller.state.isSuccess, isTrue);
        expect(controller.phrases, isEmpty);
      },
    );
  });
}

class _ControlledQuickPhraseService implements QuickPhraseService {
  final ValueNotifier<List<QuickPhraseItem>> _notifier =
      ValueNotifier<List<QuickPhraseItem>>(const <QuickPhraseItem>[]);

  Future<void>? nextLoadFuture;
  Future<QuickPhraseItem>? nextAddFuture;

  void setPhrases(List<QuickPhraseItem> items) {
    _notifier.value = List<QuickPhraseItem>.unmodifiable(items);
  }

  @override
  ValueListenable<List<QuickPhraseItem>> get phrases => _notifier;

  @override
  Future<void> load({String? category}) async {
    final future = nextLoadFuture;
    nextLoadFuture = null;
    if (future != null) {
      await future;
    }
  }

  @override
  Future<QuickPhraseItem> add(QuickPhraseDraft draft) async {
    final future = nextAddFuture;
    nextAddFuture = null;
    if (future != null) {
      return future;
    }
    throw UnimplementedError();
  }

  @override
  Future<QuickPhraseItem> update(int id, QuickPhraseDraft draft) =>
      throw UnimplementedError();

  @override
  Future<void> remove(int id) => throw UnimplementedError();

  @override
  void dispose() => _notifier.dispose();
}
