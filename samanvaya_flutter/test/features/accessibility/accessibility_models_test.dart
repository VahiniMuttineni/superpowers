import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/accessibility/models/accessibility_feature_state.dart';
import 'package:samanvaya/features/accessibility/models/schedule_entry.dart';
import 'package:samanvaya/features/accessibility/models/sensory_profile.dart';

void main() {
  group('ScheduleEntry', () {
    const valid = ScheduleEntry(
      id: 'item-1',
      title: 'Morning stretch',
      timeLabel: '07:30 AM',
      iconKey: 'self_improvement',
      notes: 'Gentle 5 minute routine',
      isCompleted: false,
      sortOrder: 0,
    );

    test('validates required fields and max title length', () {
      expect(valid.isValid, isTrue);
      expect(valid.validate(), isNull);

      expect(
        valid.copyWith(id: '   ').validate(),
        'Schedule entry ID cannot be empty.',
      );
      expect(
        valid.copyWith(title: '').validate(),
        'Schedule title cannot be empty.',
      );
      expect(
        valid.copyWith(title: 'a' * 80).isValid,
        isTrue,
      );
      expect(
        valid.copyWith(title: 'a' * 81).validate(),
        'Schedule title must be 80 characters or fewer.',
      );
      expect(
        valid.copyWith(timeLabel: ' ').validate(),
        'Time label cannot be empty.',
      );
      expect(
        valid.copyWith(iconKey: '').validate(),
        'Icon key cannot be empty.',
      );
      expect(
        valid.copyWith(sortOrder: -1).validate(),
        'Sort order must be zero or greater.',
      );
    });

    test('normalized trims strings and converts blank notes to null', () {
      const messy = ScheduleEntry(
        id: ' id-1 ',
        title: '  Hydrate  ',
        timeLabel: ' 09:00 AM ',
        iconKey: ' local_drink ',
        notes: '   ',
      );

      final cleaned = messy.normalized();
      expect(cleaned.id, 'id-1');
      expect(cleaned.title, 'Hydrate');
      expect(cleaned.timeLabel, '09:00 AM');
      expect(cleaned.iconKey, 'local_drink');
      expect(cleaned.notes, isNull);
    });

    test('supports copyWith including clearNotes and value equality', () {
      final updated = valid.copyWith(
        title: 'Evening stretch',
        isCompleted: true,
        clearNotes: true,
      );
      expect(updated.title, 'Evening stretch');
      expect(updated.isCompleted, isTrue);
      expect(updated.notes, isNull);
      expect(updated == valid, isFalse);

      final duplicate = valid.copyWith();
      expect(duplicate, valid);
      expect(duplicate.hashCode, valid.hashCode);
    });
  });

  group('SensoryProfile', () {
    test('exposes defaults, validation, and clamping', () {
      const defaults = SensoryProfile.defaults();
      expect(defaults.sensoryFriendlyMode, isFalse);
      expect(defaults.simplifiedLayout, isFalse);
      expect(defaults.reduceMotion, isFalse);
      expect(defaults.highContrast, isFalse);
      expect(defaults.textScale, 1.0);
      expect(defaults.isValid, isTrue);

      expect(const SensoryProfile(textScale: 0.79).isValid, isFalse);
      expect(const SensoryProfile(textScale: 2.01).isValid, isFalse);
      expect(const SensoryProfile(textScale: double.nan).isValid, isFalse);
      expect(const SensoryProfile(textScale: double.infinity).isValid, isFalse);

      expect(const SensoryProfile(textScale: 0.5).clamped().textScale, 0.8);
      expect(const SensoryProfile(textScale: 3.0).clamped().textScale, 2.0);
      expect(
        const SensoryProfile(textScale: double.nan).clamped().textScale,
        1.0,
      );
    });

    test('supports copyWith and equality', () {
      const a = SensoryProfile(sensoryFriendlyMode: true, highContrast: true);
      final b = a.copyWith(reduceMotion: true, textScale: 1.4);

      expect(b.sensoryFriendlyMode, isTrue);
      expect(b.highContrast, isTrue);
      expect(b.reduceMotion, isTrue);
      expect(b.textScale, 1.4);
      expect(a == a.copyWith(), isTrue);
      expect(a.hashCode, a.copyWith().hashCode);
      expect(a == b, isFalse);
    });
  });

  group('AccessibilityFeatureState', () {
    test('represents all four lifecycle states accurately', () {
      const loading = AccessibilityFeatureState<int>.loading();
      expect(loading.isLoading, isTrue);
      expect(loading.hasData, isFalse);

      const success = AccessibilityFeatureState<int>.success(42);
      expect(success.isSuccess, isTrue);
      expect(success.data, 42);

      const error = AccessibilityFeatureState<int>.error('boom', data: 7);
      expect(error.isError, isTrue);
      expect(error.errorMessage, 'boom');
      expect(error.data, 7);

      const unavailable = AccessibilityFeatureState<int>.unavailable(
        'missing',
      );
      expect(unavailable.isUnavailable, isTrue);
      expect(unavailable.unavailableMessage, 'missing');
    });

    test('supports copyWith clearing fields and value equality', () {
      const initial = AccessibilityFeatureState<String>.error(
        'failed',
        data: 'cached',
      );
      final cleared = initial.copyWith(
        status: AccessibilityFeatureStatus.success,
        clearErrorMessage: true,
        isSubmitting: true,
      );
      expect(cleared.status, AccessibilityFeatureStatus.success);
      expect(cleared.errorMessage, isNull);
      expect(cleared.data, 'cached');
      expect(cleared.isSubmitting, isTrue);

      final wiped = cleared.copyWith(clearData: true);
      expect(wiped.data, isNull);
      expect(initial == initial.copyWith(), isTrue);
      expect(initial.hashCode, initial.copyWith().hashCode);
    });
  });
}
