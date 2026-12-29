import 'package:disciline/data/reports/week_review_service.dart';
import 'package:disciline/domain/export/export_codec.dart';
import 'package:disciline/domain/insights/insights.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/reports/reports.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';

// 6 December 2026 is a Sunday.

void main() {
  late DataHarness h;
  setUp(() async => h = await DataHarness.open());
  tearDown(() => h.repositories.close());

  group('week reviews', () {
    test('one record a week, whatever is done with it', () async {
      final reviews = h.services.weekReviews;
      expect(await reviews.isOpen(dec(9)), isTrue);
      await reviews.write(dec(9), '  ');
      expect(await h.repositories.weekReviews.all(), isEmpty);
      await reviews.write(dec(9), 'Good week');
      await reviews.write(dec(12), 'A good week');
      await reviews.finish(dec(6));
      final stored = (await h.repositories.weekReviews.all()).single;
      expect(stored.id, WeekReviewService.idOf(dec(6)));
      expect((stored.week, stored.reflection), (dec(6), 'A good week'));
      expect(await reviews.isOpen(dec(9)), isFalse);
      expect(await reviews.isOpen(dec(13)), isTrue);
    });

    test('putting it aside can be undone', () async {
      final undo = await h.services.weekReviews.dismiss(dec(9));
      expect(await h.services.weekReviews.isOpen(dec(9)), isFalse);
      await undo.undo();
      expect(await h.services.weekReviews.isOpen(dec(9)), isTrue);
    });

    test('a deleted reflection comes back, joined with what was written since', () async {
      final reviews = h.services.weekReviews;
      await reviews.write(dec(9), 'First');
      final first = (await reviews.of(dec(9)))!;
      await reviews.delete(first.id);
      expect(await reviews.of(dec(9)), isNull);
      expect(await reviews.isOpen(dec(9)), isFalse);
      await reviews.write(dec(9), 'Second');
      expect((await reviews.of(dec(9)))!.id, isNot(first.id));
      await reviews.restore(first.id);
      expect((await reviews.of(dec(9)))!.reflection, 'First\n\nSecond');
      expect(await reviews.watchAll().first, hasLength(1));
    });

    test('is purged after thirty days and not before', () async {
      final reviews = h.services.weekReviews;
      await reviews.write(dec(2), 'Words');
      await reviews.delete((await reviews.of(dec(2)))!.id);
      h.clock.time = DateTime(2027, 1, 8);
      await h.services.purgeExpired();
      expect(await h.repositories.weekReviews.all(includeDeleted: true), hasLength(1));
      h.clock.time = DateTime(2027, 1, 10);
      await h.services.purgeExpired();
      expect(await h.repositories.weekReviews.all(includeDeleted: true), isEmpty);
    });

    test('goes through a file, deleted ones too, and an older file still opens', () async {
      final reviews = h.services.weekReviews;
      await reviews.write(dec(2), 'كلمات');
      await reviews.write(dec(9), 'Gone');
      await reviews.delete((await reviews.of(dec(9)))!.id);
      final other = await DataHarness.open();
      addTearDown(other.repositories.close);
      final text = await h.services.backupService.exportJson();
      expect((await other.services.backupService.importJson(text)).added, 2);
      expect((await other.services.weekReviews.of(dec(2)))!.reflection, 'كلمات');
      expect(await other.repositories.weekReviews.watchDeleted().first, hasLength(1));
      final older = text
          .replaceFirst('"schemaVersion": 3', '"schemaVersion": 2')
          .replaceFirst('"weekReviews"', '"unknown"');
      expect(ExportCodec.decode(older).weekReviews, isEmpty);
    });
  });

  group('reports', () {
    Future<void> logDays(int from, int to) async {
      for (var d = from; d <= to; d++) {
        await h.logHours(d.isEven ? 8 : 5, day: dec(d));
      }
    }

    setUp(() async {
      h.goTo(1);
      await h.addTracker();
      h.goTo(20);
      await logDays(1, 19);
    });

    test('are written for finished periods only, and kept', () async {
      final reports = h.services.reports;
      expect(await reports.open(ReportKind.week, dec(20)), isNull);
      expect(await reports.open(ReportKind.month, dec(1)), isNull);
      final report = (await reports.open(ReportKind.week, dec(16)))!;
      expect(report.facts.span, DateSpan(dec(13), dec(19)));
      final again = (await reports.open(ReportKind.week, dec(13)))!;
      expect(again.text(ReportLanguage.ar).plain, report.text(ReportLanguage.ar).plain);
      expect(await h.repositories.writtenReports.all(), hasLength(1));
    });

    test('are written again when the records behind them change', () async {
      final reports = h.services.reports;
      final before = (await reports.open(ReportKind.week, dec(16)))!;
      await h.logHours(9, day: dec(15));
      final after = (await reports.open(ReportKind.week, dec(16)))!;
      expect(after.written.fingerprint, isNot(before.written.fingerprint));
      expect(await h.repositories.writtenReports.all(), hasLength(1));
      await h.services.trackerService.delete('t');
      expect(await reports.open(ReportKind.week, dec(16)), isNull);
      expect(await h.repositories.writtenReports.all(), isEmpty);
    });

    test('are all written at once, and none sounds like its neighbour', () async {
      await h.services.reports.writeAll(ReportKind.week, isWanted: () => true);
      final kept = await h.repositories.writtenReports.all()
        ..sort((a, b) => a.first.compareTo(b.first));
      expect(kept.map((r) => r.first), <LogicalDate>[LogicalDate(2026, 11, 29), dec(6), dec(13)]);
      for (var i = 1; i < kept.length; i++) {
        final shared = kept[i].plan.marks.intersection(kept[i - 1].plan.marks);
        expect(shared.where((m) => m.startsWith('phrase')), isEmpty);
      }
    });
  });

  group('a goal from tomorrow', () {
    test('leaves today and what is still logged today as they were', () async {
      h.goTo(10);
      await h.addTracker();
      await h.logHours(6);
      final undo = await h.services.trackerService.setGoalFromTomorrow(
        't',
        const Goal.atLeast(6 * 3600),
      );
      await h.logHours(1);
      Future<TrackerScorer> scorer() async => TrackerScorer(
        tracker: (await h.repositories.trackers.get('t'))!,
        entries: await h.repositories.entries.all(),
      );
      expect((await scorer()).on(dec(10)).score, 7 / 8);
      h.goTo(11);
      await h.logHours(6);
      expect((await scorer()).on(dec(11)).score, 1);
      expect((await scorer()).on(dec(10)).score, 7 / 8);
      await undo.undo();
      final tracker = (await h.repositories.trackers.get('t'))!;
      expect(tracker.goal, const Goal.atLeast(8 * 3600));
      expect(tracker.history, hasLength(1));
    });

    test('another change today takes its place', () async {
      h.goTo(1);
      await h.addTracker();
      h.goTo(10);
      await h.services.trackerService.setGoalFromTomorrow('t', const Goal.atLeast(3600));
      await h.services.trackerService.setGoalFromTomorrow('t', const Goal.atLeast(7200));
      final waiting = (await h.repositories.trackers.get('t'))!;
      expect(waiting.history.map((r) => r.effectiveFrom), <LogicalDate>[dec(1), dec(11)]);
      await h.services.trackerService.save(waiting.copyWith(goal: const Goal.atLeast(5400)));
      final now = (await h.repositories.trackers.get('t'))!;
      expect(now.history.map((r) => r.effectiveFrom), <LogicalDate>[dec(1), dec(10)]);
    });
  });
}
