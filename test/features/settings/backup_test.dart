import 'dart:convert';

import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/export/export_codec.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  for (final language in languages) {
    testWidgets('export, then import on another device ($language)', (tester) async {
      final from = await openHarness(tester, language: language);
      await db(tester, () async {
        await from.addTracker();
        await from.logHours(2);
        final gone = await from.logHours(3);
        await from.services.entryService.delete(gone.id);
        await from.services.timerService.start('t');
        await from.services.settings.update((s) => s.copyWith(dayStartHour: 3));
      });
      final files = MemoryFiles();
      final l10n = await pumpSettings(tester, from.services, files: files);
      await tapText(tester, l10n.settingsExportJson);
      final name = files.saved.keys.single;
      expect(name, 'disciline-2026-12-10-1200.json');
      expect(find.textContaining(name), findsOneWidget);
      expect(playedOn(from.services).last, FeedbackToken.success);

      final to = await openHarness(tester, language: language);
      files.toOpen = files.saved.values.single;
      await pumpSettings(tester, to.services, files: files);
      await tapText(tester, l10n.settingsImport);
      expect(find.text(l10n.settingsImportTitle), findsOneWidget);
      expect(find.text(l10n.settingsImportNew(1)), findsNWidgets(2), reason: 'tracker and entry');
      expect(find.text(l10n.settingsImportArchiveCount(1)), findsOneWidget);
      expect(find.text(l10n.settingsImportTimer(1)), findsOneWidget);
      expect(find.textContaining('2026'), findsOneWidget, reason: 'Western digits');
      expect(
        tester.widget<AppToggle>(find.byType(AppToggle)).value,
        isTrue,
        reason: 'an empty device is being restored',
      );
      expect(
        await db(tester, () => to.repositories.trackers.all(includeDeleted: true)),
        isEmpty,
        reason: 'nothing is written before the user agrees',
      );

      await tester.tap(find.text(l10n.settingsImportAction));
      await settle(tester);
      expect(find.text(l10n.settingsImportDone), findsOneWidget);
      expect(to.services.settings.value, from.services.settings.value);
      await db(tester, () async {
        final settings = from.services.settings.value.toMap();
        expect(
          await to.services.backupService.bundle(settings: settings),
          await from.services.backupService.bundle(settings: settings),
        );
      });
      for (final harness in [from, to]) {
        await db(tester, () async {
          for (final timer in await harness.repositories.timers.all()) {
            await harness.services.timerService.discard(timer.trackerId);
          }
        });
      }
    });

    testWidgets('says why a file cannot be used ($language)', (tester) async {
      final harness = await openHarness(tester, language: language);
      final files = MemoryFiles();
      final l10n = await pumpSettings(tester, harness.services, files: files);
      final cases = <String, String>{
        'hello': l10n.settingsImportNotExport,
        '{"app": "other"}': l10n.settingsImportNotExport,
        '{"app": "disciline", "schemaVersion": 99}': l10n.settingsImportNewer,
        '{"app": "disciline", "schemaVersion": 1}': l10n.settingsImportDamaged,
      };
      for (final MapEntry(key: text, value: message) in cases.entries) {
        files.offer(text);
        await tapText(tester, l10n.settingsImport);
        expect(find.text(message), findsOneWidget, reason: text);
        expect(playedOn(harness.services).last, FeedbackToken.error);
      }
      files.toOpen = utf8.encode('hello').sublist(0, 2)..[0] = 0xFF;
      await tapText(tester, l10n.settingsImport);
      expect(find.text(l10n.settingsImportNotExport), findsOneWidget);
    });
  }

  testWidgets('cancelling the summary changes nothing', (tester) async {
    final from = await openHarness(tester);
    await db(tester, from.addTracker);
    final to = await openHarness(tester);
    final files = MemoryFiles()..offer((await db(tester, from.services.backupService.exportJson)));
    final l10n = await pumpSettings(tester, to.services, files: files);
    await tapText(tester, l10n.settingsImport);
    await tester.tap(find.text(l10n.actionCancel));
    await settle(tester);
    expect(await db(tester, to.repositories.trackers.all), isEmpty);
    expect(find.text(l10n.settingsImportHint), findsOneWidget);
  });

  testWidgets('a device in use keeps its settings unless asked', (tester) async {
    final harness = await openHarness(tester);
    await db(tester, harness.addTracker);
    final text = await db(
      tester,
      () => harness.services.backupService.exportJson(
        settings: const AppSettings(languageCode: 'en', dayStartHour: 2).toMap(),
      ),
    );
    final files = MemoryFiles()..offer(text);
    final l10n = await pumpSettings(tester, harness.services, files: files);
    await tapText(tester, l10n.settingsImport);
    expect(find.text(l10n.settingsImportNothing), findsOneWidget);
    expect(tester.widget<AppToggle>(find.byType(AppToggle)).value, isFalse);

    await tester.tap(find.byType(AppToggle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.settingsImportAction));
    await settle(tester);
    expect(harness.services.settings.value.dayStartHour, 2);
  });

  testWidgets('the summary warns of what a newer file deletes here', (tester) async {
    final harness = await openHarness(tester);
    final services = harness.services;
    final text = await db(tester, () async {
      await harness.addTracker();
      final entry = await harness.logHours(1);
      await harness.logHours(2);
      final bundle = await services.backupService.bundle();
      final later = harness.clock.now().toUtc().add(const Duration(hours: 1));
      final json = ExportCodec.toJson(bundle);
      json['entries'] = <Object?>[
        for (final e in bundle.entries)
          (e.id == entry.id ? e.copyWith(updatedAt: later, deletedAt: later) : e).toJson(),
        // An entry nobody has a tracker for.
        Entry(
          id: 'lost',
          trackerId: 'nobody',
          day: LogicalDate(2026, 12, 9),
          loggedAt: later,
          createdAt: later,
          updatedAt: later,
        ).toJson(),
      ];
      return jsonEncode(json);
    });
    final files = MemoryFiles()..offer(text);
    final l10n = await pumpSettings(tester, services, files: files);
    await tapText(tester, l10n.settingsImport);
    expect(find.text(l10n.settingsImportDeleted(1)), findsOneWidget);
    expect(find.text(l10n.settingsImportDeletedHint), findsOneWidget);
    expect(find.text(l10n.settingsImportKept(2)), findsOneWidget);
    expect(find.text(l10n.settingsImportOrphans(1)), findsOneWidget);
    await tester.tap(find.text(l10n.settingsImportAction));
    await settle(tester);
    expect(await db(tester, harness.repositories.entries.all), hasLength(1));
  });

  testWidgets('CSV says when there is nothing to export, then exports', (tester) async {
    final harness = await openHarness(tester);
    final files = MemoryFiles()..downloads = true;
    final l10n = await pumpSettings(tester, harness.services, files: files);
    await tapText(tester, l10n.settingsExportCsv);
    expect(find.text(l10n.settingsExportEmpty), findsOneWidget);
    expect(files.saved, isEmpty);

    await db(tester, () async {
      await harness.addTracker();
      await harness.logHours(2);
    });
    await tapText(tester, l10n.settingsExportCsv);
    expect(find.textContaining('Download started'), findsOneWidget);
    expect(utf8.decode(files.saved.values.single), contains('Tracker t'));
  });

  testWidgets('a cancelled or failed save is told apart', (tester) async {
    final harness = await openHarness(tester);
    final files = MemoryFiles()..cancelsSave = true;
    final l10n = await pumpSettings(tester, harness.services, files: files);
    await tapText(tester, l10n.settingsExportJson);
    expect(find.text(l10n.settingsExportJsonHint), findsOneWidget);

    files.failure = StateError('disk full');
    await tapText(tester, l10n.settingsExportJson);
    expect(tester.takeException(), isStateError);
    expect(find.text(l10n.settingsExportFailed), findsOneWidget);
  });
}
