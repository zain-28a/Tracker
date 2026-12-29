import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/entry/entry_list.dart';
import 'package:disciline/features/entry/entry_sheet.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'support.dart';

const List<SelectOption> _options = <SelectOption>[
  SelectOption(id: 'a', label: 'Physics'),
  SelectOption(id: 'b', label: 'Maths'),
];

void main() {
  for (final language in languages) {
    group('[$language]', () {
      Future<EntryApp> open(
        WidgetTester tester,
        List<FieldDefinition> fields, {
        Goal goal = const Goal.none(),
        EntryMode entryMode = EntryMode.many,
        DateTime? now,
        DateTime? day,
      }) async {
        final app = await EntryApp.start(tester, language: language);
        if (now != null) app.data.clock.time = now;
        await app.addTracker(fields, goal: goal, entryMode: entryMode);
        await app.open((context) => showEntrySheet(context, trackerId: 't', day: day));
        return app;
      }

      Future<FieldValue?> saved(EntryApp app, [String field = 'f']) async {
        await app.tapLabel(app.l10n.actionSave);
        expect(app.played.last, FeedbackToken.success);
        return (await app.entries()).single.values[field];
      }

      bool canSave(EntryApp app) =>
          app.tester
              .widget<PrimaryButton>(
                find.ancestor(
                  of: find.text(app.l10n.actionSave),
                  matching: find.byType(PrimaryButton),
                ),
              )
              .onPressed !=
          null;

      testWidgets('number: typed on the pad, corrected with the stepper', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.number(id: 'f', name: 'Pages', unit: 'p'),
        ], goal: const Goal.atLeast(20));
        expect(canSave(app), isFalse);
        await app.type('12');
        await app.tapLabel(app.l10n.entryIncrease('Pages'));
        expect(await saved(app), const NumberValue(13));
        expect(find.bySemanticsLabel('13'), findsWidgets);
      });

      testWidgets('duration: wheels, then the pad in minutes', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.duration(id: 'f', name: 'Time'),
        ], goal: const Goal.atLeast(3600));
        expect(canSave(app), isFalse, reason: 'nobody turned the wheels');
        await app.turn(app.l10n.entryHours, 2);
        expect(canSave(app), isTrue);
        await app.tapLabel(app.l10n.entryKeypad);
        expect(find.bySemanticsLabel('120 ${app.l10n.unitMinuteShort}'), findsOneWidget);
        await app.tapLabel(app.l10n.entryPadDelete);
        await app.type('5');
        expect(await saved(app), const DurationValue(Duration(minutes: 125)));
      });

      testWidgets('a limit accepts zero: a clean day', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.duration(id: 'f', name: 'Phone'),
        ], goal: const Goal.atMost(7200));
        expect(await saved(app), const DurationValue(Duration.zero));
      });

      testWidgets('time range: the length follows the wheels', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.timeRange(id: 'f', name: 'Session'),
        ]);
        // Opens on the hour that ends now, 11:00 to 12:00.
        await app.turn(app.l10n.entryHours, -1);
        expect(find.bySemanticsLabel(RegExp('^(\u2067\u200F)?2 ')), findsWidgets);
        final value = await saved(app) as TimeRangeValue?;
        expect(value!.start.toLocal(), DateTime(2026, 12, 10, 10));
        expect(value.end.toLocal(), DateTime(2026, 12, 10, 12));
      });

      testWidgets('time range: an end still ahead cannot be saved', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.timeRange(id: 'f', name: 'Session'),
        ]);
        await app.tap(find.bySemanticsLabel(RegExp('^${app.l10n.entryEnd}: ')));
        await app.turn(app.l10n.entryHours, 1);
        expect(find.text(app.l10n.entryRangeAhead), findsOneWidget);
        expect(canSave(app), isFalse);
      });

      testWidgets('time of day', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.timeOfDay(id: 'f', name: 'Woke up'),
        ]);
        await app.turn(app.l10n.entryHours, -3);
        expect(await saved(app), const TimeOfDayValue.at(9, 0));
      });

      testWidgets('yes or no', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.yesNo(id: 'f', name: 'Prayed'),
        ]);
        await app.tapLabel('Prayed: ${app.l10n.entryNo}');
        expect(await saved(app), const YesNoValue(false));
      });

      testWidgets('rating', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.rating(id: 'f', name: 'Mood', max: 10),
        ]);
        expect(canSave(app), isFalse);
        await app.tapLabel('Mood: ${app.l10n.entryRatingOf(7, 10)}');
        expect(await saved(app), const RatingValue(7));
      });

      testWidgets('single and multi select, and text, beside a primary field', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.singleSelect(id: 'f', name: 'Subject', options: _options),
          FieldDefinition.multiSelect(
            id: 'm',
            name: 'Kind',
            options: <SelectOption>[
              SelectOption(id: 'c', label: 'Reading'),
              SelectOption(id: 'd', label: 'Writing'),
            ],
          ),
          FieldDefinition.text(id: 'n', name: 'Note'),
        ]);
        await app.tapLabel('Physics');
        await app.tapLabel('Maths');
        await app.tapLabel('Reading');
        await app.tapLabel('Writing');
        await tester.enterText(find.byType(EditableText), ' chapter 3 ');
        await app.settle();
        expect(await saved(app), const SingleSelectValue('b'));
        final values = (await app.entries()).single.values;
        expect(values['m'], const MultiSelectValue(<String>{'c', 'd'}));
        expect(values['n'], const TextValue('chapter 3'));
      });

      testWidgets('an optional wheel field opens on demand and can be cleared', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.yesNo(id: 'f', name: 'Ran'),
          FieldDefinition.timeOfDay(id: 'w', name: 'When'),
        ]);
        expect(find.byType(WheelPicker), findsNothing);
        await app.tapLabel('${app.l10n.entryAddValue}: When');
        expect(find.byType(WheelPicker), findsWidgets);
        await app.tapLabel(app.l10n.entryClearValue('When'));
        expect(find.byType(WheelPicker), findsNothing);
        expect(await saved(app, 'w'), isNull);
      });

      testWidgets('the total rolls, and the sheet leaves unless touched', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.number(id: 'f', name: 'Pages'),
        ]);
        await app.type('8');
        await app.tapLabel(app.l10n.actionSave);
        expect(find.text(app.l10n.actionDone), findsOneWidget);
        await app.settle(const Duration(seconds: 2));
        expect(find.byType(NumberPad), findsNothing);

        await app.open((context) => showEntrySheet(context, trackerId: 't'));
        await app.type('5');
        await app.tapLabel(app.l10n.actionSave);
        expect(find.bySemanticsLabel('13'), findsOneWidget);
        await app.type('2');
        await app.settle(const Duration(seconds: 3));
        expect(find.byType(NumberPad), findsOneWidget);
        expect(await app.entries(), hasLength(2));
      });

      testWidgets('edit, then delete and undo', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[
          FieldDefinition.number(id: 'f', name: 'Pages'),
        ]);
        await app.run(() async {
          for (final n in <double>[4, 6]) {
            await app.data.services.entryService.log(
              trackerId: 't',
              values: <String, FieldValue>{'f': NumberValue(n)},
            );
          }
        });
        await app.open((context) => showEntrySheet(context, trackerId: 't'));
        expect(find.bySemanticsLabel('10'), findsOneWidget);

        await app.tapLabel(app.l10n.entryEditRow('6'));
        expect(find.text(app.l10n.entryEditing), findsOneWidget);
        await app.tapLabel(app.l10n.entryPadDelete);
        await app.type('9');
        await app.tapLabel(app.l10n.entrySaveChanges);
        expect(find.bySemanticsLabel('13'), findsOneWidget);
        expect(await app.entries(), hasLength(2));

        await app.tapLabel(app.l10n.entryEditRow('9'));
        await app.tapLabel(app.l10n.actionDelete);
        expect(await app.entries(), hasLength(1));
        expect(find.text(app.l10n.entryDeleted), findsOneWidget);
        await app.tapLabel(app.l10n.actionUndo);
        expect(await app.entries(), hasLength(2));
        expect(find.bySemanticsLabel('13'), findsOneWidget);
      });

      testWidgets('an entry id opens the sheet editing that entry, on its day', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[
          FieldDefinition.number(id: 'f', name: 'Pages'),
        ]);
        final logged = await app.run(
          () async => <Entry>[
            for (final n in <double>[4, 6])
              await app.data.services.entryService.log(
                trackerId: 't',
                values: <String, FieldValue>{'f': NumberValue(n)},
                day: dec(8),
              ),
          ],
        );
        await app.open(
          (context) => showEntrySheet(context, trackerId: 't', entryId: logged.first.id),
        );
        expect(find.text(app.l10n.entryEditing), findsOneWidget);
        await app.tapLabel(app.l10n.entryPadDelete);
        await app.type('9');
        await app.tapLabel(app.l10n.entrySaveChanges);
        final values = <String, FieldValue?>{
          for (final entry in await app.entries()) entry.id: entry.values['f'],
        };
        expect(values, <String, FieldValue>{
          logged.first.id: const NumberValue(9),
          logged.last.id: const NumberValue(6),
        });
        expect((await app.entries()).every((entry) => entry.day == dec(8)), isTrue);
      });

      testWidgets('an entry id that is gone opens the given day as usual', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.yesNo(id: 'f', name: 'Ran'),
        ]);
        await app.open(
          (context) => showEntrySheet(
            context,
            trackerId: 't',
            day: DateTime(2026, 12, 9, 12),
            entryId: 'gone',
          ),
        );
        expect(find.text(app.l10n.entryYesterday), findsOneWidget);
        expect(find.text(app.l10n.entryEditing), findsNothing);
        expect(canSave(app), isTrue);
      });

      testWidgets('swiping a row away deletes it', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.yesNo(id: 'f', name: 'Ran'),
        ]);
        await app.tapLabel(app.l10n.actionSave);
        await tester.drag(find.byType(SwipeActionRow), Offset(language == 'ar' ? 160 : -160, 0));
        await app.settle(const Duration(milliseconds: 1200));
        expect(await app.entries(), isEmpty);
        expect(find.text(app.l10n.entryDeleted), findsOneWidget);
      });

      testWidgets("once a day: the sheet edits the day's one entry", (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[
          FieldDefinition.number(id: 'f', name: 'Weight', unit: 'kg'),
        ], entryMode: EntryMode.once);
        await app.run(
          () => app.data.services.entryService.log(
            trackerId: 't',
            values: const <String, FieldValue>{'f': NumberValue(70)},
          ),
        );
        await app.open((context) => showEntrySheet(context, trackerId: 't'));
        expect(find.byType(EntryList), findsNothing);
        await app.tapLabel(app.l10n.entryIncrease('Weight'));
        await app.tapLabel(app.l10n.entrySaveChanges);
        expect((await app.entries()).single.values['f'], const NumberValue(71));

        await app.tapLabel(app.l10n.actionDelete);
        expect(await app.entries(), isEmpty);
        expect(canSave(app), isFalse);
        await app.tapLabel(app.l10n.actionUndo);
        expect((await app.entries()).single.values['f'], const NumberValue(71));
        expect(find.text(app.l10n.entrySaveChanges), findsOneWidget);
      });

      testWidgets('skip a day and undo it', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.yesNo(id: 'f', name: 'Ran'),
        ]);
        await app.tapLabel(app.l10n.entrySkipDay);
        expect((await app.entries()).single.isSkip, isTrue);
        expect(find.text(app.l10n.entrySkippedNote), findsOneWidget);
        await app.tapLabel(app.l10n.entryUndoSkip);
        expect(await app.entries(), isEmpty);
        expect(find.text(app.l10n.entrySkippedNote), findsNothing);
      });

      testWidgets('at 02:00 today is still yesterday, and the future is closed', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.yesNo(id: 'f', name: 'Ran'),
        ], now: DateTime(2026, 12, 11, 2));
        expect(find.text(app.l10n.entryToday), findsOneWidget);
        final next = find.bySemanticsLabel(app.l10n.entryNextDay);
        expect(
          tester
              .widget<IconCircleButton>(
                find.ancestor(of: next, matching: find.byType(IconCircleButton)),
              )
              .onPressed,
          isNull,
        );
        await app.tapLabel(app.l10n.actionSave);
        expect((await app.entries()).single.day, dec(10));
      });

      testWidgets('a past day, by the stepper and by the calendar', (tester) async {
        final app = await open(tester, const <FieldDefinition>[
          FieldDefinition.yesNo(id: 'f', name: 'Ran'),
        ], now: DateTime(2026, 12, 11, 5, 1));
        await app.tapLabel(app.l10n.entryPreviousDay);
        expect(find.text(app.l10n.entryYesterday), findsOneWidget);
        await app.tapLabel(app.l10n.actionSave);
        expect((await app.entries()).single.day, dec(10));

        await app.tap(find.bySemanticsLabel(RegExp('^${app.l10n.entryPickDay}, ')));
        await app.tap(find.text('3'));
        await app.tapLabel(app.l10n.actionSave);
        expect((await app.entries()).map((e) => e.day), <LogicalDate>[dec(3), dec(10)]);
      });

      testWidgets('the day passed in is found by its logical day', (tester) async {
        final app = await open(
          tester,
          const <FieldDefinition>[FieldDefinition.timeRange(id: 'f', name: 'Session')],
          now: DateTime(2026, 12, 10, 4, 30),
          day: DateTime(2026, 12, 9, 4, 59),
        );
        // The 8th runs until 05:00 on the 9th; 03:30 to 04:30 is its end.
        final value = await saved(app) as TimeRangeValue?;
        expect((await app.entries()).single.day, dec(8));
        expect(value!.start.toLocal(), DateTime(2026, 12, 9, 3, 30));
      });
    });
  }
}
