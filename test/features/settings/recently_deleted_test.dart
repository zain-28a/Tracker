import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/settings/deleted/deleted_row.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  for (final language in languages) {
    testWidgets('restores a tracker and takes it back ($language)', (tester) async {
      final harness = await openHarness(tester, language: language);
      final services = harness.services;
      await db(tester, () async {
        await harness.addTracker();
        final entry = await harness.logHours(1.5);
        await services.entryService.delete(entry.id);
        await services.trackerService.delete('t');
      });
      harness.goTo(20);
      final l10n = await pumpSettings(tester, services);
      await tapText(tester, l10n.settingsDeleted);
      expect(find.byType(DeletedRow), findsOneWidget);
      expect(find.textContaining(l10n.settingsDeletedDaysLeft(20)), findsOneWidget);
      expect(find.text(l10n.settingsDeletedHidden(1)), findsOneWidget);

      await tester.tap(find.text(l10n.settingsDeletedRestore));
      await _untilToast(tester);
      expect(await db(tester, harness.repositories.trackers.all), hasLength(1));
      expect(find.text(l10n.settingsDeletedRestored('Tracker t')), findsOneWidget);
      // Now the entry, whose tracker is back.
      expect(find.byType(DeletedRow), findsOneWidget);
      expect(
        find.textContaining('1 ${l10n.unitHourShort} 30 ${l10n.unitMinuteShort}'),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.actionUndo));
      await settle(tester);
      expect(await db(tester, harness.repositories.trackers.all), isEmpty);
    });
  }

  testWidgets('tasks, lists, appointments, notes and folders come back too', (tester) async {
    final harness = await openHarness(tester);
    final services = harness.services;
    await db(tester, () async {
      final task = await services.tasks.tasks.save(services.tasks.tasks.draft(title: 'Essay'));
      final list = await services.tasks.lists.create(name: 'Home', color: 0xFF62D2A2);
      final series = await services.appointments.create(
        AppointmentDetails(
          title: 'Dentist',
          time: AllDaySpan.on(services.today),
          color: 0xFF62D2A2,
        ),
      );
      final note = await services.notes.save(services.notes.draft().copyWith(title: 'Idea'));
      final folder = await services.noteFolders.create('Drafts');
      await services.tasks.tasks.delete(<String>[task.id]);
      await services.tasks.lists.delete(list.id);
      await services.appointments.deleteSeries(series.id);
      await services.notes.delete(<String>[note.id]);
      await services.noteFolders.delete(folder.id);
    });
    final l10n = await pumpSettings(tester, services);
    await tapText(tester, l10n.settingsDeleted);
    expect(find.byType(DeletedRow), findsNWidgets(5));
    for (var left = 5; left > 0; left--) {
      await tester.tap(find.text(l10n.settingsDeletedRestore).first);
      await _untilToast(tester);
      expect(find.byType(DeletedRow), findsNWidgets(left - 1));
    }
    expect(await db(tester, harness.repositories.tasks.tasks.all), hasLength(1));
    expect(await db(tester, harness.repositories.agenda.series.all), hasLength(1));
    expect(await db(tester, harness.repositories.notes.all), hasLength(1));
  });

  for (final language in languages) {
    testWidgets('fits a small phone with large text ($language)', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final harness = await openHarness(tester, language: language);
      await db(tester, () async {
        await harness.addTracker();
        await harness.services.entryService.delete((await harness.logHours(1.5)).id);
      });
      final l10n = await pumpSettings(tester, harness.services, size: const Size(320, 640));
      await tapText(tester, l10n.settingsDeleted);
      expect(find.text(l10n.settingsDeletedDaysLeft(30)), findsOneWidget);
      // Western digits in both languages.
      expect(find.textContaining('10'), findsWidgets);
      expect(find.textContaining(RegExp('[٠-٩]')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('undo brings back the entry that gave way', (tester) async {
    final harness = await openHarness(tester);
    final services = harness.services;
    late Entry first;
    late Entry second;
    await db(tester, () async {
      await harness.addTracker(entryMode: EntryMode.once);
      first = await harness.logHours(1);
      await services.entryService.delete(first.id);
      second = await harness.logHours(2);
    });
    // Reduced motion: the row goes without closing its gap first.
    await db(
      tester,
      () => services.settings.update((s) => s.copyWith(motion: MotionPreference.reduced)),
    );
    final l10n = await pumpSettings(tester, services);
    await tapText(tester, l10n.settingsDeleted);
    await tester.tap(find.text(l10n.settingsDeletedRestore));
    await _untilToast(tester);
    Future<String?> live() async => (await db(tester, harness.repositories.entries.all)).single.id;
    expect(await live(), first.id);
    await tester.tap(find.text(l10n.actionUndo));
    await settle(tester);
    expect(await live(), second.id);
  });

  testWidgets('says when there is nothing', (tester) async {
    final harness = await openHarness(tester);
    final l10n = await pumpSettings(tester, harness.services);
    await tapText(tester, l10n.settingsDeleted);
    expect(find.text(l10n.settingsDeletedEmpty), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(l10n.actionBack));
    await settle(tester);
    expect(find.text(l10n.settingsLanguage), findsOneWidget);
  });
}

/// Pumps until the toast is in, without letting its time run out.
Future<void> _untilToast(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await db(tester, () async {});
    await tester.pump(const Duration(milliseconds: 30));
  }
}
