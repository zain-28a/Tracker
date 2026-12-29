import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/trackers/editor/editor_templates.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/data_harness.dart';
import '../../../support/domain_fixtures.dart';
import '../../../support/test_app.dart';
import 'editor_harness.dart';

Future<void> _twoFields(DataHarness data) => data.services.trackerService.save(
  trackerWith(schedule: const Schedule.daily()).copyWith(
    name: 'Study',
    fields: const <FieldDefinition>[
      FieldDefinition.duration(id: 'f', name: 'Time'),
      FieldDefinition.number(id: 'n', name: 'Pages', unit: 'pages'),
    ],
  ),
);

void main() {
  group('validation', () {
    inBothLanguages('names what is missing, then clears', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      expect(find.text(l10n.editorNameMissing), findsNothing);
      await editor.save();
      expect(find.text(l10n.editorNameMissing), findsOneWidget);
      expect(find.text(l10n.editorFieldsMissing), findsOneWidget);
      expect(
        (editor.data.services.feedback as RecordingFeedback).played,
        contains(FeedbackToken.error),
      );
      expect(await editor.stored(), isEmpty);

      await editor.name('Water');
      expect(find.text(l10n.editorNameMissing), findsNothing);
      await editor.addFirst(FieldType.number);
      expect(find.text(l10n.editorFieldsMissing), findsNothing);
      await editor.segment(l10n.editorGoalAtLeast);
      expect(find.text(l10n.editorGoalValueMissing), findsOneWidget);
      await editor.tapText(l10n.editorGoalTarget);
      await editor.keys('0');
      expect(find.text(l10n.editorGoalValueZero), findsOneWidget);
      await editor.keys('8');
      await editor.done();
      await editor.tap(find.byKey(const ValueKey<ScheduleType>(ScheduleType.weekdays)));
      expect(find.text(l10n.editorScheduleNoDays), findsOneWidget);
      await editor.save();
      expect(await editor.stored(), isEmpty);
      await editor.tap(find.byKey(const ValueKey<String>('weekday-5')));
      await editor.save();
      expect((await editor.only()).goal, const Goal.atLeast(8));
    });

    inBothLanguages('field names and choices', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      await editor.name('Gym');
      await editor.addFirst(FieldType.singleSelect);
      await editor.save();
      expect(find.text(l10n.editorOptionBlank), findsOneWidget);
      await editor.tapText(l10n.editorFieldType('singleSelect'));
      await editor.type(l10n.editorFieldName, '');
      expect(find.text(l10n.editorFieldNameMissing), findsWidgets);
      await editor.type(l10n.editorFieldName, 'Place');
      await editor.tap(find.bySemanticsLabel(l10n.editorOptionRemove));
      expect(find.text(l10n.editorOptionsMissing), findsWidgets);
      await editor.tapText(l10n.editorOptionAdd);
      await editor.type(l10n.editorOptionHint(1), 'Home');
      await editor.done();
      await editor.addNext(
        FieldType.text,
        settings: () async {
          await editor.type(l10n.editorFieldName, 'place');
          expect(find.text(l10n.editorFieldNameTaken), findsWidgets);
          await editor.type(l10n.editorFieldName, 'Note');
        },
      );
      await editor.save();
      expect((await editor.only()).fields.map((f) => f.name), <String>['Place', 'Note']);
    });

    testWidgets('bounds the wrong way round', (tester) async {
      final editor = await EditorHarness.open(tester);
      final l10n = editor.l10n;
      await editor.name('Range');
      await editor.addFirst(FieldType.number);
      await editor.segment(l10n.editorGoalBetween);
      await editor.tapText(l10n.editorGoalLowest);
      await editor.keys('9');
      await editor.done();
      await editor.keys('5');
      await editor.done();
      await editor.save();
      expect(find.text(l10n.editorGoalOrder), findsOneWidget);
      expect(await editor.stored(), isEmpty);
    });
  });

  group('editing', () {
    inBothLanguages('keeps the past and starts the new goal today', (tester, language) async {
      final editor = await EditorHarness.open(
        tester,
        language: language,
        trackerId: 't',
        prepare: (data) async {
          await _twoFields(data);
          await data.logHours(1, day: dec(9));
        },
      );
      final l10n = editor.l10n;
      expect(find.text(l10n.editorTitleEdit), findsOneWidget);
      expect(find.text(l10n.editorTemplatesTitle), findsNothing);
      expect(find.text(l10n.editorGoalHistory), findsOneWidget);
      // The logged field keeps its type; the other may still change.
      await editor.tap(find.descendant(of: find.byType(GroupedRow), matching: find.text('Time')));
      expect(find.text(l10n.editorFieldTypeFixed), findsOneWidget);
      expect(find.text(l10n.editorFieldChangeType), findsNothing);
      await editor.done();
      await editor.name('Physics');
      await editor.segment(l10n.editorGoalAtMost);
      await editor.save();

      final tracker = await editor.only();
      expect(tracker.id, 't');
      expect(tracker.name, 'Physics');
      expect(tracker.goal, const Goal.atMost(7200));
      final entries = (await tester.runAsync(() => editor.data.repositories.entries.all()))!;
      expect(entries.single.snapshot!.goal, const Goal.atLeast(3600));
    });

    inBothLanguages('main field, type, order and removal with undo', (tester, language) async {
      final editor = await EditorHarness.open(
        tester,
        language: language,
        trackerId: 't',
        prepare: _twoFields,
      );
      final l10n = editor.l10n;
      await editor.tap(find.byKey(const ValueKey<String>('main-n')));
      expect(find.text(l10n.editorGoalPreviewNone), findsOneWidget);
      // The goal of the first field is still there on the way back.
      await editor.tap(find.byKey(const ValueKey<String>('main-f')));
      expect(find.textContaining(l10n.editorHours(1)), findsOneWidget);

      await editor.tap(find.descendant(of: find.byType(GroupedRow), matching: find.text('Pages')));
      await editor.tapText(l10n.editorFieldChangeType);
      await editor.tap(find.byKey(const ValueKey<FieldType>(FieldType.rating)));
      expect(find.text(l10n.editorRatingMax), findsOneWidget);
      await editor.done();

      final from = tester.getCenter(find.byKey(const ValueKey<String>('handle-1')));
      final drag = await tester.startGesture(from);
      for (var i = 0; i < 8; i++) {
        await drag.moveBy(const Offset(0, -10));
        await tester.pump(const Duration(milliseconds: 40));
      }
      await drag.up();
      await editor.settle();

      await editor.tap(find.descendant(of: find.byType(GroupedRow), matching: find.text('Time')));
      await editor.tapText(l10n.editorFieldRemove);
      expect(find.text(l10n.editorFieldRemoved('Time')), findsOneWidget);
      await editor.tapText(l10n.actionUndo);
      await editor.save();

      final tracker = await editor.only();
      expect(tracker.fields.map((f) => f.id), <String>['n', 'f']);
      expect(tracker.fields.first.type, FieldType.rating);
      expect(tracker.primaryFieldId, 'f');
      expect(tracker.goal, const Goal.atLeast(3600));
      expect(tester.takeException(), isNull);
    });

    inBothLanguages('swiping a field away', (tester, language) async {
      final editor = await EditorHarness.open(
        tester,
        language: language,
        trackerId: 't',
        prepare: _twoFields,
      );
      await tester.drag(
        find.descendant(of: find.byType(GroupedRow), matching: find.text('Pages')),
        Offset(language == 'ar' ? 220 : -220, 0),
      );
      await editor.settle();
      expect(find.text(editor.l10n.editorFieldRemoved('Pages')), findsOneWidget);
      await editor.save();
      expect((await editor.only()).fields.single.id, 'f');
    });

    inBothLanguages('a tracker that is gone', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language, trackerId: 'gone');
      expect(find.text(editor.l10n.editorMissing), findsOneWidget);
      await editor.tapText(editor.l10n.actionBack);
      expect(find.text('open'), findsOneWidget);
    });
  });

  group('leaving', () {
    inBothLanguages('brings a discarded draft back', (tester, language) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      await editor.name('Reading');
      await editor.addFirst(FieldType.yesNo);
      await editor.tap(find.bySemanticsLabel(l10n.actionClose));
      expect(find.text('open'), findsOneWidget);
      expect(await editor.stored(), isEmpty);
      expect(find.text(l10n.editorDiscarded), findsOneWidget);
      await editor.tapText(l10n.actionUndo);
      expect(find.text('Reading'), findsOneWidget);
      await editor.save();
      expect((await editor.only()).name, 'Reading');
    });

    testWidgets('says nothing when nothing changed', (tester) async {
      final editor = await EditorHarness.open(tester);
      await editor.tap(find.bySemanticsLabel(editor.l10n.actionClose));
      expect(find.text('open'), findsOneWidget);
      expect(find.text(editor.l10n.editorDiscarded), findsNothing);
    });
  });

  group('examples', () {
    for (final template in EditorTemplate.values) {
      inBothLanguages('${EnumName(template).name} fills a form that can be saved', (
        tester,
        language,
      ) async {
        final editor = await EditorHarness.open(tester, language: language);
        await editor.tap(find.byKey(ValueKey<EditorTemplate>(template)));
        expect(await editor.stored(), isEmpty, reason: 'nothing is created by choosing');
        await editor.save();
        final tracker = await editor.only();
        expect(tracker.name, template.name(editor.l10n));
        expect(tracker.goal.isSet, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    inBothLanguages('gives back what it replaced, and goes on a second tap', (
      tester,
      language,
    ) async {
      final editor = await EditorHarness.open(tester, language: language);
      final l10n = editor.l10n;
      final water = find.byKey(const ValueKey<EditorTemplate>(EditorTemplate.water));
      await editor.tap(water);
      await editor.tap(water);
      expect(find.text(l10n.editorFieldsEmpty), findsOneWidget);
      await editor.name('Mine');
      await editor.tap(water);
      expect(find.text('Mine'), findsNothing);
      await editor.tapText(l10n.actionUndo);
      expect(find.text('Mine'), findsOneWidget);
    });
  });

  for (final language in languages) {
    for (final size in const <Size>[Size(320, 640), Size(390, 844), Size(1280, 800)]) {
      testWidgets('lays out at ${size.width.toInt()} wide ($language)', (tester) async {
        final editor = await EditorHarness.open(tester, language: language, size: size);
        await editor.tap(find.byKey(const ValueKey<EditorTemplate>(EditorTemplate.sleep)));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
