import 'package:disciline/domain/models/models.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'editor_harness.dart';

void main() {
  group('field types', () {
    for (final type in FieldType.values) {
      inBothLanguages('creates a ${type.name} field', (tester, language) async {
        final editor = await EditorHarness.open(tester, language: language);
        final l10n = editor.l10n;
        await editor.name('  My tracker ');
        await editor.addFirst(
          type,
          settings: () async {
            switch (type) {
              case FieldType.number:
                await editor.type(l10n.editorUnitHint, ' km ');
              case FieldType.rating:
                await editor.tap(find.bySemanticsLabel(l10n.editorIncrease));
                await editor.tap(find.bySemanticsLabel(l10n.editorIncrease));
              case FieldType.singleSelect || FieldType.multiSelect:
                await editor.type(l10n.editorOptionHint(1), 'Gym');
                await editor.tapText(l10n.editorOptionAdd);
                await editor.type(l10n.editorOptionHint(2), 'Home');
              default:
                break;
            }
          },
        );
        await editor.save();

        final tracker = await editor.only();
        expect(editor.result, tracker.id);
        expect(tracker.name, 'My tracker');
        final field = tracker.fields.single;
        expect(field.type, type);
        expect(field.name, l10n.editorFieldType(type.name));
        expect(tracker.primaryFieldId, field.id);
        if (type == FieldType.number) expect(field.unit, 'km');
        if (type == FieldType.rating) expect(field.ratingMax, 7);
        if (type.hasOptions) {
          expect(field.options.map((o) => o.label), <String>['Gym', 'Home']);
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('goals', () {
    inBothLanguages('at least, on a number typed on the pad', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      await editor.name('Protein');
      await editor.addFirst(
        FieldType.number,
        settings: () => editor.type(l10n.editorUnitHint, 'g'),
      );
      await editor.segment(l10n.editorGoalAtLeast);
      expect(find.text(l10n.editorGoalSet), findsOneWidget);
      await editor.tapText(l10n.editorGoalTarget);
      await editor.keys('120');
      await editor.done();
      expect(find.textContaining('120 g'), findsWidgets);
      expect(find.textContaining('60 g'), findsOneWidget);
      await editor.save();
      expect((await editor.only()).goal, const Goal.atLeast(120));
    });

    inBothLanguages('at most, on a duration', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      await editor.name('Phone');
      await editor.addFirst(FieldType.duration);
      await editor.segment(l10n.editorGoalAtMost);
      expect(find.textContaining(l10n.editorHours(4)), findsOneWidget);
      expect(find.textContaining(l10n.editorGoalPreviewLogZero), findsOneWidget);
      await editor.tapText(l10n.editorGoalLimit);
      await editor.turnWheel();
      await editor.done();
      await editor.save();
      expect((await editor.only()).goal, const Goal.atMost(3 * 3600));
    });

    inBothLanguages('between two numbers, one after the other', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      await editor.name('Calories');
      await editor.addFirst(FieldType.number);
      await editor.segment(l10n.editorGoalBetween);
      await editor.tapText(l10n.editorGoalLowest);
      await editor.keys('18');
      await editor.done();
      // The second value is asked for at once.
      expect(find.byType(NumberPad), findsOneWidget);
      await editor.keys('22');
      await editor.done();
      await editor.save();
      expect((await editor.only()).goal, const Goal.between(18, 22));
    });

    inBothLanguages('on a rating, stepped in place', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      await editor.name('Mood');
      await editor.addFirst(FieldType.rating);
      await editor.segment(l10n.editorGoalAtLeast);
      await editor.tap(find.bySemanticsLabel(l10n.editorDecrease));
      expect(find.text(l10n.editorGoalPreviewRatingAtLeast('3', '5')), findsOneWidget);
      await editor.save();
      expect((await editor.only()).goal, const Goal.atLeast(3));
    });

    inBothLanguages('before a time of day', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      await editor.name('Wake up');
      await editor.addFirst(FieldType.timeOfDay);
      await editor.segment(l10n.editorGoalBefore);
      expect(find.textContaining('8:00'), findsWidgets);
      await editor.save();
      expect((await editor.only()).goal, const Goal.atMost(8 * 60));
    });

    inBothLanguages('none, and nothing to schedule', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      await editor.name('Weight');
      await editor.addFirst(FieldType.number);
      expect(find.text(l10n.editorGoalPreviewNone), findsOneWidget);
      expect(find.text(l10n.editorScheduleNeedsGoal), findsOneWidget);
      await editor.save();
      final tracker = await editor.only();
      expect(tracker.goal, const Goal.none());
      expect(tracker.schedule, isNull);
    });
  });

  group('schedules', () {
    Future<EditorHarness> doneTracker(WidgetTester tester, String language) async {
      final editor = await EditorHarness.open(tester, language: language);
      await editor.name('Stretch');
      await editor.addFirst(FieldType.yesNo);
      return editor;
    }

    inBothLanguages('every day', (tester, language) async {
      final editor = await doneTracker(tester, language);
      expect(find.text(editor.l10n.editorSchedulePreviewDaily), findsOneWidget);
      await editor.save();
      expect((await editor.only()).schedule, const Schedule.daily());
    });

    inBothLanguages('chosen days, from Sunday', (tester, language) async {
      final editor = await doneTracker(tester, language);
      await editor.tap(find.byKey(const ValueKey<ScheduleType>(ScheduleType.weekdays)));
      final sunday = tester.getCenter(find.byKey(const ValueKey<String>('weekday-7')));
      final monday = tester.getCenter(find.byKey(const ValueKey<String>('weekday-1')));
      expect(sunday.dx, lessThan(monday.dx), reason: 'the week runs left to right');
      await editor.tap(find.byKey(const ValueKey<String>('weekday-7')));
      await editor.tap(find.byKey(const ValueKey<String>('weekday-2')));
      final days = language == 'ar' ? 'الأحد والثلاثاء' : 'Sunday and Tuesday';
      expect(find.text(editor.l10n.editorSchedulePreviewWeekdays(2, days)), findsOneWidget);
      // A third day, with the plural and the conjunction Arabic asks for.
      await editor.tap(find.byKey(const ValueKey<String>('weekday-4')));
      final sentence = language == 'ar'
          ? 'الهدف مطلوب أيام الأحد والثلاثاء والخميس.'
          : 'The goal is due on Sunday, Tuesday and Thursday.';
      expect(find.text(sentence), findsOneWidget);
      await editor.save();
      expect((await editor.only()).schedule, const Schedule.weekdays(<int>{7, 2, 4}));
    });

    inBothLanguages('times a week', (tester, language) async {
      final editor = await doneTracker(tester, language);
      await editor.tap(find.byKey(const ValueKey<ScheduleType>(ScheduleType.timesPerWeek)));
      await editor.tap(find.bySemanticsLabel(editor.l10n.editorIncrease));
      expect(find.text(editor.l10n.editorSchedulePreviewWeekly(4)), findsOneWidget);
      await editor.save();
      expect((await editor.only()).schedule, const Schedule.timesPerWeek(4));
    });

    inBothLanguages('every few days, from a chosen day', (tester, language) async {
      final editor = await doneTracker(tester, language);
      final l10n = editor.l10n;
      await editor.tap(find.byKey(const ValueKey<ScheduleType>(ScheduleType.everyNDays)));
      await editor.tap(find.bySemanticsLabel(l10n.editorIncrease));
      await editor.tapText(l10n.editorScheduleStart);
      await editor.turnWheel();
      await editor.done();
      final dates = language == 'ar'
          ? '11 ديسمبر و14 ديسمبر و17 ديسمبر'
          : '11 December, 14 December and 17 December';
      expect(find.text(l10n.editorSchedulePreviewInterval(dates)), findsOneWidget);
      await editor.save();
      expect(
        (await editor.only()).schedule,
        Schedule.everyNDays(3, anchor: LogicalDate(2026, 12, 11)),
      );
    });
  });

  inBothLanguages('icon, colours, category, entries and timeline', (tester, language) async {
    final editor = await EditorHarness.open(tester, language: language);
    final l10n = editor.l10n;
    await editor.name('Reading');
    await editor.addFirst(FieldType.duration);
    await editor.tap(find.bySemanticsLabel(l10n.editorIconChange));
    await editor.tap(find.byKey(const ValueKey<String>('icon-book')));
    await editor.done();
    await editor.tap(find.byKey(const ValueKey<String>('color-green')));
    await editor.segment(l10n.editorEntryOnce);
    await editor.tapText(l10n.editorCategory);
    await editor.type(l10n.editorCategoryNew, 'Study');
    await editor.tapText(l10n.actionAdd);
    await editor.tap(find.byType(AppToggle));
    await editor.save();

    final tracker = await editor.only();
    expect(tracker.icon, 'book');
    expect(tracker.color, 0xFF62D2A2);
    expect(tracker.entryMode, EntryMode.once);
    expect(tracker.showOnTimeline, isFalse);
    final categories = (await tester.runAsync(() => editor.data.repositories.categories.all()))!;
    expect(categories.single.name, 'Study');
    expect(tracker.categoryId, categories.single.id);
  });
}
