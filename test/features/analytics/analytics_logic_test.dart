import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:disciline/features/analytics/logic/analytics_period.dart';
import 'package:disciline/features/analytics/logic/analytics_report.dart';
import 'package:disciline/features/analytics/logic/analytics_text.dart';
import 'package:disciline/features/analytics/logic/summary.dart';
import 'package:disciline/features/analytics/logic/time_stats.dart';
import 'package:disciline/features/analytics/logic/tracker_report.dart';
import 'package:disciline/ui/charts/chart_buckets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

AnalyticsPeriod _week(int day) => AnalyticsPeriod.containing(PeriodKind.week, dec(day));

AnalyticsReport _report(
  List<Tracker> trackers,
  List<Entry> entries, {
  AnalyticsPeriod? period,
  int today = 19,
  List<Category> categories = const <Category>[],
}) => AnalyticsReport.build(
  period: period ?? _week(19),
  today: dec(today),
  trackers: trackers,
  categories: categories,
  entries: entries,
);

void main() {
  test('a sign stays in front of the number it belongs to', () {
    expect(AnalyticsText.signed(3, '3'), '\u2066+3\u2069');
    expect(AnalyticsText.signed(-1, '\u20661,200\u2069'), '\u2066\u22121,200\u2069');
    expect(AnalyticsText.signed(1, '2 h 5 min'), '\u2066+2\u2069 h 5 min');
  });

  group('AnalyticsPeriod', () {
    test('a week runs from Sunday to Saturday', () {
      final week = _week(16);
      expect((week.first, week.last), (dec(13), dec(19)));
      expect(_week(13), week);
      expect(week.previous.last, dec(12));
      expect(week.next.first, dec(20));
    });

    test('months and years step across their ends', () {
      final month = AnalyticsPeriod.containing(PeriodKind.month, dec(31));
      expect(month.next.first, LogicalDate(2027, 1, 1));
      expect(month.next.next.last, LogicalDate(2027, 2, 28));
      expect(month.withKind(PeriodKind.year, dec(1)).last, dec(31));
    });

    test('a new length keeps today, or the end of an earlier period', () {
      expect(_week(16).withKind(PeriodKind.day, dec(15)).first, dec(15));
      expect(_week(3).withKind(PeriodKind.day, dec(15)).first, dec(5));
    });
  });

  group('AnalyticsReport', () {
    final a = trackerWith(id: 'a', categoryId: 'c');
    final b = trackerWith(id: 'b', categoryId: 'deleted', goal: const Goal.atMost(3600));
    final category = Category(
      id: 'c',
      name: 'C',
      createdAt: fixtureInstant,
      updatedAt: fixtureInstant,
    );
    final entries = <Entry>[
      minutesOn(a, dec(13), 60),
      minutesOn(a, dec(14), 30),
      minutesOn(a, dec(16), 45),
      minutesOn(b, dec(14), 90),
      minutesOn(b, dec(8), 20),
      skipOn(a, dec(15)),
    ];
    final scorers = <TrackerScorer>[
      TrackerScorer(tracker: a, entries: entries),
      TrackerScorer(tracker: b, entries: entries),
    ];

    test('its numbers are those of the domain, up to today', () {
      final report = _report(<Tracker>[a, b], entries, categories: <Category>[category], today: 16);
      expect(report.adherence, Adherence.ofPeriod(scorers, dec(13), dec(16)));
      expect(report.previousAdherence, Adherence.ofPeriod(scorers, dec(6), dec(12)));
      expect(report.series.map((p) => p.value), <double?>[
        for (var d = 13; d <= 16; d++) Adherence.ofDay(scorers, dec(d)),
        null,
        null,
        null,
      ]);
      expect(report.categories.map((c) => c.category?.id), <String?>['c', null]);
      expect(report.categories.first.adherence, scorers.first.adherence(dec(13), dec(16)));
      expect(
        report.categories.last.trackers.single.adherence,
        scorers.last.adherence(dec(13), dec(16)),
      );
    });

    test('a day shows the seven days up to it, a year its weeks', () {
      final day = _report(
        <Tracker>[a],
        entries,
        period: AnalyticsPeriod.containing(PeriodKind.day, dec(16)),
      );
      expect(day.series.first.first, dec(10));
      expect(day.series.last.first, dec(16));
      expect(day.adherence, scorers.first.on(dec(16)).score);

      final year = _report(
        <Tracker>[a],
        entries,
        period: AnalyticsPeriod.containing(PeriodKind.year, dec(16)),
      );
      final week = year.series.singleWhere((p) => p.first == dec(13));
      expect(week.value, Adherence.ofPeriod(<TrackerScorer>[scorers.first], dec(13), dec(19)));
      expect(year.series.last.last, dec(31));
    });
  });

  group('Summary', () {
    Tracker timed(String id) => trackerWith(id: id, goal: const Goal.atLeast(7200));

    test('says nothing when there is little to go on', () {
      final t = timed('a');
      expect(Summary.of(_report(<Tracker>[t], <Entry>[minutesOn(t, dec(13), 120)])), isNull);
      expect(Summary.of(_report(const <Tracker>[], const <Entry>[])), isNull);
    });

    test('a perfect week comes first', () {
      final t = timed('a');
      final summary = Summary.of(
        _report(<Tracker>[t], <Entry>[for (var d = 13; d <= 19; d++) minutesOn(t, dec(d), 120)]),
      );
      expect(summary, isA<AllMet>());
    });

    test('more time is reported with the exact gain, but not for a limit', () {
      List<Entry> logs(Tracker t) => <Entry>[
        for (var d = 6; d <= 9; d++) minutesOn(t, dec(d), 60),
        for (var d = 13; d <= 16; d++) minutesOn(t, dec(d), 90),
      ];
      final more = timed('a');
      final summary = Summary.of(_report(<Tracker>[more], logs(more)));
      expect((summary! as MoreTime).gain, const Duration(hours: 2));

      final limit = trackerWith(id: 'b', goal: const Goal.atMost(3600));
      expect(Summary.of(_report(<Tracker>[limit], logs(limit))), isNot(isA<MoreTime>()));
    });

    test('a limit kept on most days', () {
      final t = trackerWith(goal: const Goal.atMost(3600));
      final summary = Summary.of(
        _report(
          <Tracker>[t],
          <Entry>[
            for (var d = 6; d <= 12; d++) minutesOn(t, dec(d), 30),
            for (var d = 13; d <= 19; d++) minutesOn(t, dec(d), d == 14 ? 120 : 30),
          ],
        ),
      );
      final kept = summary! as WithinLimit;
      expect((kept.met, kept.days), (6, 7));
    });
  });

  group('ClockStats', () {
    test('averages across midnight', () {
      final stats = ClockStats.of(<double>[23 * 60 + 50, 10])!;
      expect(stats.mean % 1440, closeTo(0, 1e-6));
      expect(stats.spread, closeTo(10, 1e-6));
    });

    test('has no answer for nothing or for opposite times', () {
      expect(ClockStats.of(const <double>[]), isNull);
      expect(ClockStats.of(const <double>[0, 720]), isNull);
    });
  });

  group('TrackerReport', () {
    TrackerReport build(
      Tracker tracker,
      List<Entry> entries, {
      PeriodKind kind = PeriodKind.week,
      int today = 16,
    }) => TrackerReport.build(
      tracker: tracker,
      entries: entries,
      period: AnalyticsPeriod.containing(kind, dec(16)),
      today: dec(today),
      dayStartHour: 5,
    );

    test('time adds up, with rate and streak from the scorer', () {
      final t = trackerWith();
      final entries = <Entry>[
        minutesOn(t, dec(14), 60),
        minutesOn(t, dec(15), 40),
        minutesOn(t, dec(15), 50),
        minutesOn(t, dec(16), 60),
      ];
      final report = build(t, entries);
      final scorer = TrackerScorer(tracker: t, entries: entries);
      expect(report.value, 210 * 60);
      expect(report.dailyAverage, 70 * 60);
      expect(report.chartGoal, 3600);
      expect(report.buckets.map((b) => b.value), <double?>[
        null, 3600, 5400, 3600, null, null, null, //
      ]);
      expect(report.rate!.met, scorer.rate(dec(16)).met);
      expect(report.streak!.current, 3);
    });

    test('a running total behind the last period is not called a loss', () {
      final t = trackerWith();
      final entries = <Entry>[minutesOn(t, dec(8), 100), minutesOn(t, dec(14), 60)];
      expect(build(t, entries).change, isNull);
      expect(build(t, entries, today: 25).change, -40 * 60);
      expect(build(t, <Entry>[...entries, minutesOn(t, dec(15), 60)]).change, 20 * 60);
    });

    test('yes days are counted by week in a month', () {
      final t = trackerWith(type: FieldType.yesNo, goal: const Goal.none());
      final report = build(t, <Entry>[
        logOn(t, dec(14), const YesNoValue(true)),
        logOn(t, dec(15), const YesNoValue(false)),
        logOn(t, dec(16), const YesNoValue(true)),
      ], kind: PeriodKind.month);
      expect(report.value, 2);
      expect(report.bucketSize, BucketSize.week);
      expect(report.heatmap[dec(15)]!.goalMet, isFalse);
      expect(report.heatmap[dec(16)]!.goalMet, isTrue);
    });

    test('time ranges give average start and end', () {
      final t = trackerWith(type: FieldType.timeRange, goal: const Goal.none());
      TimeRangeValue night(int day, int minute) => TimeRangeValue(
        start: DateTime(2026, 12, day, 23, minute),
        end: DateTime(2026, 12, day + 1, 7, minute),
      );
      final report = build(t, <Entry>[
        logOn(t, dec(14), night(14, 0)),
        logOn(t, dec(15), night(15, 30)),
      ]);
      expect(report.starts!.mean, closeTo(23 * 60 + 15, 1e-6));
      expect(report.ends!.mean, closeTo(7 * 60 + 15, 1e-6));
      expect(report.starts!.spread, closeTo(15, 1e-6));
      expect(report.rate, isNull);
    });
  });
}
