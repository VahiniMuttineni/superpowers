// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/features/accessibility/models/schedule_entry.dart';
import 'package:samanvaya/features/accessibility/widgets/alert_channel_warning_dialog.dart';
import 'package:samanvaya/features/accessibility/widgets/preference_toggle_tile.dart';
import 'package:samanvaya/features/accessibility/widgets/quick_phrase_editor_sheet.dart';
import 'package:samanvaya/features/accessibility/widgets/quick_phrase_tile.dart';
import 'package:samanvaya/features/accessibility/widgets/schedule_entry_card.dart';
import 'package:samanvaya/features/accessibility/widgets/schedule_entry_editor_sheet.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AppTheme.build(),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
  }

  group('ScheduleEntryCard', () {
    testWidgets('displays details and invokes toggle, edit, and delete', (
      tester,
    ) async {
      var toggled = false;
      var edited = false;
      var deleted = false;

      const entry = ScheduleEntry(
        id: 'card-1',
        title: 'Take medicine',
        timeLabel: '09:00 AM',
        iconKey: 'alarm',
        notes: 'With water',
      );

      await tester.pumpWidget(
        wrap(
          ScheduleEntryCard(
            entry: entry,
            onToggleCompleted: () => toggled = true,
            onEdit: () => edited = true,
            onDelete: () => deleted = true,
          ),
        ),
      );

      expect(find.text('Take medicine'), findsOneWidget);
      expect(find.text('09:00 AM'), findsOneWidget);
      expect(find.text('With water'), findsOneWidget);
      expect(find.text('Planned'), findsOneWidget);

      await tester.tap(find.text('Complete'));
      await tester.tap(find.byTooltip('Edit'));
      await tester.tap(find.byTooltip('Delete'));
      await tester.pump();

      expect(toggled, isTrue);
      expect(edited, isTrue);
      expect(deleted, isTrue);
    });
  });

  group('ScheduleEntryEditorSheet', () {
    testWidgets('validates required title and time then submits entry', (
      tester,
    ) async {
      ScheduleEntry? saved;

      await tester.pumpWidget(
        wrap(
          ScheduleEntryEditorSheet(
            idGenerator: () => 'new-entry',
            nextSortOrder: 5,
            onSave: (entry) => saved = entry,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('schedule_save_button')));
      await tester.pump();

      expect(find.text('Schedule title cannot be empty.'), findsOneWidget);
      expect(find.text('Time label cannot be empty.'), findsOneWidget);
      expect(saved, isNull);

      await tester.enterText(
        find.byKey(const Key('schedule_title_field')),
        '  Evening walk  ',
      );
      await tester.enterText(
        find.byKey(const Key('schedule_time_field')),
        '06:30 PM',
      );
      await tester.enterText(
        find.byKey(const Key('schedule_notes_field')),
        'Around the park',
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Walk'));
      await tester.tap(find.byKey(const Key('schedule_save_button')));
      await tester.pumpAndSettle();

      expect(saved, isNotNull);
      expect(saved!.id, 'new-entry');
      expect(saved!.title, 'Evening walk');
      expect(saved!.timeLabel, '06:30 PM');
      expect(saved!.iconKey, 'directions_walk');
      expect(saved!.notes, 'Around the park');
      expect(saved!.sortOrder, 5);
    });
  });

  group('PreferenceToggleTile', () {
    testWidgets('renders title/description and fires callback', (tester) async {
      bool? latest;

      await tester.pumpWidget(
        wrap(
          PreferenceToggleTile(
            title: 'High contrast',
            description: 'Stronger borders and text contrast.',
            value: false,
            onChanged: (next) => latest = next,
          ),
        ),
      );

      expect(find.text('High contrast'), findsOneWidget);
      expect(find.text('Stronger borders and text contrast.'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(latest, isTrue);
    });
  });

  group('AlertChannelWarningDialog', () {
    testWidgets('supports keep alerts on, override, and strict block modes', (
      tester,
    ) async {
      bool? result;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: <Widget>[
                  ElevatedButton(
                    onPressed: () async {
                      result = await AlertChannelWarningDialog.show(context);
                    },
                    child: const Text('Open override dialog'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      result = await AlertChannelWarningDialog.show(
                        context,
                        allowOverride: false,
                      );
                    },
                    child: const Text('Open block dialog'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open override dialog'));
      await tester.pumpAndSettle();
      expect(find.text('All alert channels will be off'), findsOneWidget);
      await tester.tap(find.byKey(const Key('alert_warning_keep_button')));
      await tester.pumpAndSettle();
      expect(result, isFalse);

      await tester.tap(find.text('Open override dialog'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('alert_warning_disable_button')));
      await tester.pumpAndSettle();
      expect(result, isTrue);

      await tester.tap(find.text('Open block dialog'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('alert_warning_disable_button')),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('alert_warning_keep_button')));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });
  });

  group('QuickPhraseTile', () {
    testWidgets('supports selection, favorite, edit, and delete callbacks', (
      tester,
    ) async {
      var selected = false;
      var favorited = false;
      var edited = false;
      var deleted = false;

      await tester.pumpWidget(
        wrap(
          QuickPhraseTile(
            label: 'Water',
            phraseText: 'May I have some water?',
            category: 'needs',
            isSelected: true,
            onTap: () => selected = true,
            onToggleFavorite: () => favorited = true,
            onEdit: () => edited = true,
            onDelete: () => deleted = true,
          ),
        ),
      );

      expect(find.text('Water'), findsOneWidget);
      expect(find.text('May I have some water?'), findsOneWidget);
      expect(find.text('needs'), findsOneWidget);

      await tester.tap(find.text('Water'));
      await tester.tap(find.byTooltip('Add to favorites'));
      await tester.tap(find.byTooltip('Edit phrase'));
      await tester.tap(find.byTooltip('Delete phrase'));
      await tester.pump();

      expect(selected, isTrue);
      expect(favorited, isTrue);
      expect(edited, isTrue);
      expect(deleted, isTrue);
    });
  });

  group('QuickPhraseEditorSheet', () {
    testWidgets('validates fields and category slug then submits', (
      tester,
    ) async {
      QuickPhraseFormValue? submitted;

      await tester.pumpWidget(
        wrap(
          QuickPhraseEditorSheet(onSubmit: (value) => submitted = value),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('phrase_category_field')),
        'Bad Category!',
      );
      await tester.tap(find.byKey(const Key('phrase_save_button')));
      await tester.pump();

      expect(find.text('Label cannot be empty.'), findsOneWidget);
      expect(find.text('Phrase text cannot be empty.'), findsOneWidget);
      expect(
        find.text('Use lowercase letters, numbers, hyphens, or underscores.'),
        findsOneWidget,
      );
      expect(submitted, isNull);

      await tester.enterText(
        find.byKey(const Key('phrase_label_field')),
        '  Thank you  ',
      );
      await tester.enterText(
        find.byKey(const Key('phrase_text_field')),
        'Thank you for your help!',
      );
      await tester.enterText(
        find.byKey(const Key('phrase_category_field')),
        'greetings',
      );
      await tester.tap(find.byType(Switch));
      await tester.tap(find.byKey(const Key('phrase_save_button')));
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!.label, 'Thank you');
      expect(submitted!.phraseText, 'Thank you for your help!');
      expect(submitted!.category, 'greetings');
      expect(submitted!.isFavorite, isTrue);
    });
  });
}
