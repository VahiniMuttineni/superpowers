import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/mock_preferences_service.dart';
import 'package:samanvaya/core/services/preferences_service.dart';

void main() {
  group('PreferencesValidation', () {
    test('accepts valid accessible defaults', () {
      const defaults = UserPreferencesDraft();
      final result = PreferencesValidation.validateAndNormalize(defaults);

      expect(result.preferredLanguage, 'en');
      expect(result.voiceLocale, isNull);
      expect(result.textScale, 1.0);
      expect(result.highContrast, isFalse);
      expect(result.reduceMotion, isFalse);
      expect(result.sensoryFriendlyMode, isFalse);
      expect(result.simplifiedLayout, isFalse);
      expect(result.captionsEnabled, isTrue);
      expect(result.audioAlertsEnabled, isTrue);
      expect(result.hapticAlertsEnabled, isTrue);
      expect(result.visualAlertsEnabled, isTrue);
    });

    test('trims locale tags and normalizes blank voiceLocale to null', () {
      final result = PreferencesValidation.validateAndNormalize(
        const UserPreferencesDraft(
          preferredLanguage: ' en-US ',
          voiceLocale: '   ',
        ),
      );

      expect(result.preferredLanguage, 'en-US');
      expect(result.voiceLocale, isNull);
    });

    test('rejects invalid preferredLanguage and voiceLocale tags', () {
      expect(
        () => PreferencesValidation.validateAndNormalize(
          const UserPreferencesDraft(preferredLanguage: ''),
        ),
        throwsA(isA<PreferencesValidationException>()),
      );
      expect(
        () => PreferencesValidation.validateAndNormalize(
          const UserPreferencesDraft(preferredLanguage: 'english_invalid'),
        ),
        throwsA(isA<PreferencesValidationException>()),
      );
      expect(
        () => PreferencesValidation.validateAndNormalize(
          const UserPreferencesDraft(voiceLocale: 'x'),
        ),
        throwsA(isA<PreferencesValidationException>()),
      );
      expect(
        () => PreferencesValidation.validateAndNormalize(
          const UserPreferencesDraft(preferredLanguage: 'en-123456789012345'),
        ),
        throwsA(isA<PreferencesValidationException>()),
      );
    });

    test('rejects out-of-range, NaN, and infinite textScale values', () {
      for (final invalid in [0.79, 2.01, double.nan, double.infinity]) {
        expect(
          () => PreferencesValidation.validateAndNormalize(
            UserPreferencesDraft(textScale: invalid),
          ),
          throwsA(isA<PreferencesValidationException>()),
        );
      }
    });
  });

  group('MockPreferencesService', () {
    late MockPreferencesService service;

    setUp(() {
      service = MockPreferencesService();
    });

    tearDown(() {
      service.dispose();
    });

    test('warns before disabling all three alert channels', () {
      const safeDraft = UserPreferencesDraft(
        audioAlertsEnabled: false,
        hapticAlertsEnabled: false,
        visualAlertsEnabled: true,
      );
      const unsafeDraft = UserPreferencesDraft(
        audioAlertsEnabled: false,
        hapticAlertsEnabled: false,
        visualAlertsEnabled: false,
      );

      expect(service.wouldDisableAllAlerts(safeDraft), isFalse);
      expect(service.wouldDisableAllAlerts(unsafeDraft), isTrue);
    });

    test(
      'creates version 1 on first sync and increments on matching write',
      () async {
        await service.update(
          const UserPreferencesDraft(
            highContrast: true,
            sensoryFriendlyMode: true,
            simplifiedLayout: true,
            textScale: 1.25,
          ),
        );
        expect(service.state.value.isDirty, isTrue);

        await service.syncWithServer();
        expect(service.state.value.isDirty, isFalse);
        expect(service.state.value.baseServerVersion, 1);
        expect(service.serverCopy?.version, 1);

        await service.update(
          service.state.value.current.copyWith(reduceMotion: true),
        );
        await service.syncWithServer();

        expect(service.state.value.baseServerVersion, 2);
        expect(service.serverCopy?.version, 2);
        expect(service.state.value.current.reduceMotion, isTrue);
      },
    );

    test(
      'preserves unsynced local edits on optimistic-concurrency conflict',
      () async {
        await service.syncWithServer();
        expect(service.state.value.baseServerVersion, 1);

        // Local device makes an unsynced edit.
        await service.update(
          const UserPreferencesDraft(
            textScale: 1.5,
            sensoryFriendlyMode: true,
          ),
        );

        // Another device updates the server row to version 2.
        service.simulateRemoteServerUpdate(
          const UserPreferencesDraft(
            textScale: 1.1,
            highContrast: true,
          ),
        );

        await service.syncWithServer();

        final conflicted = service.state.value;
        expect(conflicted.hasConflict, isTrue);
        expect(conflicted.isDirty, isTrue);
        expect(conflicted.current.textScale, 1.5);
        expect(conflicted.current.sensoryFriendlyMode, isTrue);
        expect(conflicted.conflictServerCopy?.version, 2);
        expect(conflicted.conflictServerCopy?.values.highContrast, isTrue);
      },
    );

    test(
      'resolveConflict supports keeping local edits or adopting server',
      () async {
        await service.syncWithServer();
        await service.update(const UserPreferencesDraft(textScale: 1.6));
        service.simulateRemoteServerUpdate(
          const UserPreferencesDraft(highContrast: true),
        );
        await service.syncWithServer();

        await service.resolveConflict(keepLocal: true);
        expect(service.state.value.hasConflict, isFalse);
        expect(service.state.value.isDirty, isFalse);
        expect(service.state.value.current.textScale, 1.6);
        expect(service.state.value.baseServerVersion, 3);

        // Trigger another conflict and choose server copy.
        await service.update(const UserPreferencesDraft(textScale: 1.9));
        service.simulateRemoteServerUpdate(
          const UserPreferencesDraft(
            textScale: 1.2,
            simplifiedLayout: true,
          ),
        );
        await service.syncWithServer();

        await service.resolveConflict(keepLocal: false);
        expect(service.state.value.hasConflict, isFalse);
        expect(service.state.value.isDirty, isFalse);
        expect(service.state.value.current.textScale, 1.2);
        expect(service.state.value.current.simplifiedLayout, isTrue);
        expect(service.state.value.baseServerVersion, 4);
      },
    );

    test('keeps local changes dirty when offline', () async {
      service.simulateOffline = true;
      await service.update(const UserPreferencesDraft(highContrast: true));
      await service.syncWithServer();

      expect(service.state.value.isDirty, isTrue);
      expect(service.state.value.current.highContrast, isTrue);
      expect(service.state.value.errorMessage, isNotNull);
    });

    test(
      'resetToDefaults restores default accessibility preferences',
      () async {
        await service.update(
          const UserPreferencesDraft(
            highContrast: true,
            textScale: 1.8,
            captionsEnabled: false,
          ),
        );
        await service.resetToDefaults();

        expect(service.state.value.current, const UserPreferencesDraft());
        expect(service.state.value.isDirty, isTrue);
      },
    );
  });
}
