// How the parts added for 1.2 work together: upgrades, imports, arranged
// screens on a laptop, and pages that outlive what opened them.

import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/notes/note.dart';
import 'package:disciline/domain/reports/reports.dart';
import 'package:disciline/features/analytics/analytics_screen.dart';
import 'package:disciline/features/insights/records_screen.dart';
import 'package:disciline/features/insights/trend_screen.dart';
import 'package:disciline/features/intro/first_launch.dart';
import 'package:disciline/features/notes/logic/note_library_controller.dart';
import 'package:disciline/features/today/today_screen.dart';
import 'package:disciline/features/today/widgets/today_hero.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/data_harness.dart';
import '../support/domain_fixtures.dart';
import '../support/test_app.dart';
import 'reports/seeded.dart' as seeded;
import 'today/today_harness.dart';

void main() {
  test('who used an earlier version without storing a record sees no introduction', () async {
    final h = await DataHarness.open();
    addTearDown(h.repositories.close);
    expect(await needsIntro(h.services), isTrue);
    // What a version before the introduction wrote.
    await h.repositories.settings.write(
      const AppSettings(languageCode: 'ar').toMap()..remove('introSeen'),
    );
    expect(await needsIntro(h.services), isFalse);
    expect(h.services.settings.value.introSeen, isTrue);
  });

  test('settings from a file do not forget what was shown on this device', () {
    const here = AppSettings(introSeen: true, celebratedStreaks: <String, int>{'t': 20261210});
    final taken = const AppSettings(dayStartHour: 3).takenOverFrom(here);
    expect(taken.dayStartHour, 3);
    expect(taken.introSeen, isTrue);
    expect(taken.celebratedStreaks, here.celebratedStreaks);
  });

  test('reports of a time whose records were all deleted go too', () async {
    final h = await DataHarness.open();
    addTearDown(h.repositories.close);
    h.goTo(1);
    await h.addTracker(id: 'old');
    await h.addTracker(id: 'new');
    h.goTo(20);
    await h.logHours(5, id: 'old', day: dec(2));
    await h.logHours(5, id: 'new', day: dec(15));
    await h.services.reports.writeAll(ReportKind.week, isWanted: () => true);
    final before = (await h.repositories.writtenReports.all()).map((r) => r.first);
    expect(before, contains(LogicalDate(2026, 11, 29)));
    await h.services.trackerService.delete('old');
    await h.services.reports.writeAll(ReportKind.week, isWanted: () => true);
    expect((await h.repositories.writtenReports.all()).map((r) => r.first), <LogicalDate>[dec(13)]);
  });

  test('saving one note leaves the others in the library as they are', () async {
    final h = await DataHarness.open();
    addTearDown(h.repositories.close);
    final notes = h.services.notes;
    final one = await notes.save(notes.draft().copyWith(title: 'One'));
    final two = await notes.save(notes.draft().copyWith(title: 'Two'));
    final library = NoteLibraryController(h.services);
    addTearDown(library.dispose);
    Future<Note> shown(String id) async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return library.notes.firstWhere((note) => note.id == id);
    }

    final first = await shown(one.id), second = await shown(two.id);
    await notes.saveContent(first.copyWith(title: 'One and more'));
    expect((await shown(one.id)).title, 'One and more');
    expect(await shown(two.id), same(second));
  });

  testWidgets('both columns of Today begin at one height without the day line', (tester) async {
    final harness = await openHarness(tester, 'en');
    await addNamed(
      tester,
      harness,
      'Read',
      const FieldDefinition(id: 'f', name: 'Done', type: FieldType.yesNo),
    );
    await tester.runAsync(
      () => harness.services.settings.update(
        (s) => s.copyWith(todayLayout: const SectionLayout(hidden: <String>{'strip'})),
      ),
    );
    await pumpScreen(tester, harness, const TodayScreen(), size: const Size(1280, 800));
    final hero = tester.getTopLeft(find.byType(TodayHero));
    final tiles = find.byType(DepthTile).evaluate().map((e) {
      final box = e.renderObject! as RenderBox;
      return box.localToGlobal(Offset.zero);
    });
    final beside = tiles.where((at) => at.dx > hero.dx + 100).map((at) => at.dy);
    expect(beside.reduce((a, b) => a < b ? a : b), hero.dy);
  });

  testWidgets('a page opened from the insights lives on when the window changes', (tester) async {
    final services = await seeded.seededServices(
      tester,
      language: 'en',
      size: const Size(1280, 800),
    );
    await pumpApp(tester, const AnalyticsScreen(), services: services);
    await seeded.settle(tester);
    final trend = find.bySemanticsLabel(RegExp('^Trend'));
    await tester.ensureVisible(trend.first);
    await tester.tap(trend.first);
    await seeded.settle(tester);
    expect(find.byType(TrendScreen), findsOneWidget);
    final controller = tester.widget<TrendScreen>(find.byType(TrendScreen)).controller;

    tester.view.physicalSize = const Size(390, 844);
    await seeded.settle(tester);
    void listener() {}
    controller
      ..addListener(listener)
      ..removeListener(listener);
    await tester.tap(find.bySemanticsLabel('Back').last);
    await seeded.settle(tester);
    final records = find.bySemanticsLabel(RegExp('^Records'));
    await tester.ensureVisible(records.first);
    await tester.tap(records.first);
    await seeded.settle(tester);
    expect(find.byType(RecordsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
