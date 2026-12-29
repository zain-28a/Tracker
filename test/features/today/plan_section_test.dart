import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/today/widgets/plan_section.dart';
import 'package:disciline/features/today/widgets/timer_tile.dart';
import 'package:disciline/features/today/widgets/today_hero.dart';
import 'package:disciline/ui/charts/charts.dart';
import 'package:disciline/features/today/widgets/today_row.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tasks/support.dart';

void main() {
  for (final language in AppSettings.supportedLanguageCodes) {
    final l10n = stringsOf(language);

    testWidgets(
      '[$language] strip, adherence, timer, plan, then trackers, each only when it has something',
      (tester) async {
        final harness = await openHarness(tester, language);
        await addNamed(tester, harness, 'Water', const FieldDefinition.yesNo(id: 'f', name: 'n'));
        await pumpScreen(tester, harness, const TodayScreen());
        expect(find.byType(PlanSection), findsNothing);
        final task = await addTask(tester, harness, 'Essay', day: 10);
        await db(tester, () => harness.services.tasks.timers.start(task.id));
        await settle(tester);
        final tops = <double>[
          tester.getTopLeft(find.byType(DayStrip)).dy,
          tester.getTopLeft(find.byType(TodayHero)).dy,
          tester.getTopLeft(find.byType(TimerTile)).dy,
          tester.getTopLeft(find.byType(PlanSection)).dy,
          tester.getTopLeft(find.byType(TodayRow)).dy,
        ];
        expect(tops, <double>[...tops]..sort());
      },
    );

    testWidgets('[$language] tasks of earlier days are asked about, not carried over', (
      tester,
    ) async {
      final harness = await openHarness(tester, language);
      await addTask(tester, harness, 'Late', day: 9);
      await pumpScreen(tester, harness, const TodayScreen());
      expect(find.text('Late'), findsNothing);
      await tapText(tester, l10n.planLeftOver(1));
      await tapLabel(tester, l10n.planningToday);
      await tapText(tester, l10n.actionDone);
      expect(find.text('Late'), findsOneWidget);
      final task = await readTask(tester, harness, 'Late');
      expect((task.workDate, task.postponementCount), (TaskDate(dec(10)), 1));
      await undo(tester, language);
      expect(find.text(l10n.planLeftOver(1)), findsOneWidget);
    });
  }

  final l10n = stringsOf('en');

  testWidgets('a finished task stays, counts, and can be rated', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'Essay', day: 10);
    await addTask(tester, harness, 'Dishes', day: 10);
    await pumpScreen(tester, harness, const TodayScreen());
    await tapLabel(tester, l10n.tasksMarkDone('Essay'));
    expect(find.bySemanticsLabel(l10n.planProgress('1', '2')), findsOneWidget);
    await tapLabel(tester, l10n.planRate('Essay'));
    await tapLabel(tester, l10n.entryRatingOf(5, 5));
    expect((await readTask(tester, harness, 'Essay')).completion!.quality, 5);
  });

  testWidgets('a new day brings its own plan, and asks about the old one', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addTask(tester, harness, 'Essay', day: 10);
    await addTask(tester, harness, 'Dishes', day: 11);
    await pumpScreen(tester, harness, const TodayScreen());
    harness.goTo(11, 5);
    await tester.pump(const Duration(minutes: 1));
    await settle(tester);
    expect(find.text('Dishes'), findsOneWidget);
    expect(find.text('Essay'), findsNothing);
    expect(find.text(l10n.planLeftOver(1)), findsOneWidget);
  });
}
