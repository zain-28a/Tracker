import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/entry/add_choices.dart';
import 'package:disciline/features/entry/add_sheet.dart';
import 'package:disciline/features/entry/entry_total.dart';
import 'package:disciline/features/trackers/tracker_editor_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import 'support.dart';

const FieldDefinition _done = FieldDefinition.yesNo(id: 'f', name: 'Done');

void main() {
  test('due first, then recent, then the rest', () {
    final met = trackerWith(id: 'met', type: FieldType.yesNo, goal: const Goal.none());
    final due = trackerWith(id: 'due', type: FieldType.yesNo, goal: const Goal.none());
    final old = trackerWith(id: 'old', type: FieldType.text, goal: const Goal.none());
    final never = trackerWith(id: 'never', type: FieldType.text, goal: const Goal.none());
    final choices = AddChoices(
      trackers: <Tracker>[never, old, met, due],
      entries: <Entry>[
        logOn(old, dec(5), const TextValue('x')),
        logOn(met, dec(10), const YesNoValue(true)),
      ],
      today: dec(10),
    );
    expect(choices.matching('').map((t) => t.id), <String>['due', 'met', 'old', 'never']);
    expect(choices.isMet(met), isTrue);
    expect(choices.isMet(due), isFalse);
  });

  test('search forgives case, vowel marks and alef forms', () {
    expect(AddChoices.plain(' Study '), 'study');
    expect(AddChoices.plain('القِراءة'), AddChoices.plain('القراءه'));
    expect(AddChoices.plain('أكل'), AddChoices.plain('اكل'));
  });

  for (final language in languages) {
    group('[$language]', () {
      testWidgets('a target opens the entry sheet in place; the future waits', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.addTracker(const <FieldDefinition>[_done]);
        var closed = false;
        await app.open((context) => showAddSheet(context).then((_) => closed = true));
        expect(find.text(app.l10n.entryAddTitle), findsOneWidget);
        await app.tapLabel(app.l10n.entryAddLogTo('Study'));
        expect(find.byType(EntryTotal), findsOneWidget);
        expect(find.text(app.l10n.entryAddTitle), findsNothing);
        expect(closed, isFalse);
        await app.tapLabel(app.l10n.actionSave);
        await app.settle(const Duration(seconds: 3));
        expect(closed, isTrue);

        await app.open(showAddSheet);
        expect(find.bySemanticsLabel(app.l10n.entryAddLogToDone('Study')), findsOneWidget);
      });

      testWidgets('with no trackers it offers to create one', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        await app.open(showAddSheet);
        expect(find.text(app.l10n.entryAddEmpty), findsOneWidget);
        await app.tapLabel(app.l10n.entryAddNewTracker);
        expect(find.byType(TrackerEditorScreen), findsOneWidget);
      });

      testWidgets('many trackers bring a search', (tester) async {
        final app = await EntryApp.start(tester, language: language);
        for (var i = 1; i <= 9; i++) {
          await app.addTracker(const <FieldDefinition>[_done], id: 't$i', name: 'Tracker $i');
        }
        await app.open(showAddSheet);
        expect(find.text('Tracker 9'), findsNothing);
        await tester.enterText(find.byType(EditableText).last, 'tracker 9');
        await app.settle();
        expect(find.text('Tracker 9'), findsOneWidget);
        expect(find.text('Tracker 1'), findsNothing);
        await tester.enterText(find.byType(EditableText).last, 'zzz');
        await app.settle();
        expect(find.text(app.l10n.entryAddNoMatch), findsOneWidget);
      });
    });
  }
}
