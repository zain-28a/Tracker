import 'package:disciline/domain/insights/insights.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';
import '../../support/time_zone.dart';

// December 2026: the 1st is a Tuesday, the 6th, 13th, 20th and 27th are Sundays.

TrackerHistory minutes(
  Map<int, int> byDay, {
  Tracker? tracker,
  List<Entry> more = const <Entry>[],
}) {
  final t = tracker ?? trackerWith();
  return TrackerHistory(
    tracker: t,
    entries: <Entry>[for (final e in byDay.entries) minutesOn(t, dec(e.key), e.value), ...more],
  );
}

PersonalRecord? recordOf(List<PersonalRecord> records, RecordKind kind) =>
    records.where((r) => r.kind == kind).firstOrNull;

void main() {
  group('DateSpan', () {
    test('weeks start on Sunday and months end on their last day', () {
      expect(DateSpan.weekOf(dec(5)), DateSpan(LogicalDate(2026, 11, 29), dec(5)));
      expect(DateSpan.weekOf(dec(6)), DateSpan(dec(6), dec(12)));
      expect(DateSpan.monthOf(LogicalDate(2028, 2, 10)).last, LogicalDate(2028, 2, 29));
      expect(DateSpan(dec(6), dec(12)).before(7), DateSpan(LogicalDate(2026, 11, 29), dec(5)));
      expect(DateSpan(dec(6), dec(12)).upTo(dec(5)), isNull);
      expect(DateSpan(dec(6), dec(12)).upTo(dec(8))!.length, 3);
    });
  });

  group('statistics', () {
    test('equal values share a rank', () {
      expect(ranksOf(<double>[10, 20, 10, 5]), <double>[2.5, 4, 2.5, 1]);
    });

    test('the normal tail', () {
      expect(twoSidedP(0), closeTo(1, 1e-6));
      expect(twoSidedP(1.959964), closeTo(0.05, 1e-5));
      expect(twoSidedP(-2.575829), closeTo(0.01, 1e-5));
    });

    test('rank-sum by hand: 1 2 3 against 4 5 6', () {
      // U = 0, mean 4.5, sd sqrt(9 / 12 * 7) = 2.2913, z = 4 / 2.2913.
      expect(rankSumP(<double>[1, 2, 3], <double>[4, 5, 6]), closeTo(0.0809, 0.0005));
      expect(rankSumP(<double>[1, 1], <double>[1, 1]), 1);
    });

    test('Benjamini-Hochberg keeps everything up to the last that passes', () {
      // Limits at 0.05: 0.0125, 0.025, 0.0375, 0.05.
      expect(survivors(<double>[0.04, 0.010, 0.030, 0.026]), <bool>[true, true, true, true]);
      expect(survivors(<double>[0.2, 0.012, 0.3, 0.026]), <bool>[false, true, false, false]);
      expect(survivors(<double>[]), isEmpty);
    });

    test('Theil-Sen and Mann-Kendall', () {
      expect(medianSlope(<double>[0, 1, 2, 3], <double>[0, 1, 2, 100]), closeTo(17.1667, 1e-3));
      expect(medianSlope(<double>[0, 1, 2], <double>[0, 2, 4]), 2);
      // S = 15, var = 28.333, z = 14 / 5.3229 = 2.630.
      expect(trendP(<double>[1, 2, 3, 4, 5, 6]), closeTo(0.00853, 0.0002));
      expect(trendP(<double>[1, 1, 1, 1]), 1);
    });
  });

  group('records', () {
    final data = <int, int>{1: 60, 2: 90, 3: 30, 6: 90, 7: 45, 8: 60, 13: 20, 14: 70};

    test('best day is the first of equal ones, best week the largest sum', () {
      final records = PersonalRecords.of(minutes(data), dec(15));
      final day = recordOf(records, RecordKind.bestDay)!;
      expect(day.value, 90 * 60);
      expect(day.span, DateSpan.day(dec(2)));
      // 29 Nov to 5 Dec: 180, 6 to 12: 195, 13 to 19: 90.
      final week = recordOf(records, RecordKind.bestWeek)!;
      expect(week.value, 195 * 60);
      expect(week.span, DateSpan(dec(6), dec(12)));
    });

    test('longest run and session', () {
      final t = trackerWith();
      final records = PersonalRecords.of(
        minutes(<int, int>{4: 60, 5: 60, 6: 60, 8: 70, 9: 60}, tracker: t),
        dec(10),
      );
      final run = recordOf(records, RecordKind.longestRun)!;
      expect(run.value, 3);
      expect(run.span, DateSpan(dec(4), dec(6)));
      final session = recordOf(records, RecordKind.longestSession)!;
      expect(session.value, 70 * 60);
      expect(session.entryId, isNotNull);
    });

    test('six days are too few for a best day, and nothing gives nothing', () {
      final few = Map<int, int>.of(data)
        ..remove(13)
        ..remove(14);
      expect(recordOf(PersonalRecords.of(minutes(few), dec(15)), RecordKind.bestDay), isNull);
      expect(PersonalRecords.of(minutes(const <int, int>{}), dec(15)), isEmpty);
      expect(PersonalRecords.overall(const <TrackerHistory>[], dec(15)), isEmpty);
    });

    test('a limit has a lowest day, not a best one, and today does not count', () {
      final t = trackerWith(goal: const Goal.atMost(twoHours));
      final h = minutes(<int, int>{
        1: 100,
        2: 90,
        3: 80,
        4: 70,
        5: 95,
        6: 60,
        7: 85,
        8: 5,
      }, tracker: t);
      final records = PersonalRecords.of(h, dec(8));
      expect(recordOf(records, RecordKind.bestDay), isNull);
      expect(recordOf(records, RecordKind.bestWeek), isNull);
      expect(recordOf(records, RecordKind.lowestDay)!.span, DateSpan.day(dec(6)));
    });

    test('amounts in an old unit are not compared', () {
      final t = Tracker(
        id: 't',
        name: 'Water',
        icon: '',
        color: 0,
        fields: <FieldDefinition>[FieldDefinition.number(id: 'f', name: 'v', unit: 'l')],
        primaryFieldId: 'f',
        createdAt: fixtureInstant,
        updatedAt: fixtureInstant,
      );
      ScoringConfig unit(String unit) => ScoringConfig(
        primaryFieldId: 'f',
        primaryFieldType: FieldType.number,
        goal: const Goal.none(),
        unit: unit,
      );
      final h = TrackerHistory(
        tracker: t,
        entries: <Entry>[
          logOn(t, dec(1), const NumberValue(2000), snapshot: unit('ml')),
          for (var d = 2; d <= 9; d++)
            logOn(t, dec(d), NumberValue(d.toDouble()), snapshot: unit('l')),
        ],
      );
      expect(recordOf(PersonalRecords.of(h, dec(9)), RecordKind.bestDay)!.value, 9);
    });

    test('the best week of all goals together', () {
      final h = minutes(<int, int>{for (var d = 1; d <= 19; d++) d: d >= 6 && d <= 12 ? 60 : 30});
      final records = PersonalRecords.overall(<TrackerHistory>[h], dec(20));
      expect(recordOf(records, RecordKind.bestWeek)!.span, DateSpan(dec(6), dec(12)));
      expect(recordOf(records, RecordKind.bestWeek)!.value, 1);
      expect(recordOf(records, RecordKind.longestRun)!.value, 7);
    });
  });

  group('runs and recovery', () {
    test('misses are counted between met days, and today is still open', () {
      // Met 1 2, missed 3, met 4, missed 5 6, met 7, missed 8, met 9, 10 is today.
      final h = minutes(<int, int>{1: 60, 2: 60, 4: 60, 7: 60, 9: 60});
      final runs = RunHistory.of(h.scorer, dec(10));
      expect(runs.runs.map((r) => r.length), <int>[2, 1, 1, 1]);
      expect(runs.misses.map((m) => m.length), <int>[1, 2, 1]);
      expect(runs.misses.first.returnedOn, dec(4));
      expect(runs.isRunning, isTrue);
      expect(runs.current!.span.first, dec(9));
      expect(runs.longest!.length, 2);
      expect(runs.recovery!.misses, 3);
      expect(runs.recovery!.atNextChance, 2);
      expect(runs.recovery!.medianMissed, 1);
    });

    test('a skipped day bridges a run and the current run agrees with the scorer', () {
      final t = trackerWith();
      final h = minutes(
        <int, int>{1: 60, 3: 60, 4: 60},
        tracker: t,
        more: <Entry>[skipOn(t, dec(2))],
      );
      final runs = RunHistory.of(h.scorer, dec(4));
      expect(runs.current!.length, 3);
      expect(runs.current!.span, DateSpan(dec(1), dec(4)));
      expect(h.scorer.streak(dec(4)), isA<StreakResult>().having((s) => s.current, 'current', 3));
    });

    test('days before the first success are not a miss, and "N a week" has no recovery', () {
      final h = minutes(<int, int>{5: 60});
      expect(RunHistory.of(h.scorer, dec(6)).misses, isEmpty);
      final t = trackerWith(schedule: const Schedule.timesPerWeek(3));
      final weekly = minutes(<int, int>{1: 60, 8: 60, 15: 60, 22: 60}, tracker: t);
      expect(RunHistory.of(weekly.scorer, dec(29)).recovery, isNull);
    });
  });

  group('weekday profile', () {
    Map<LogicalDate, double> weeks(int count, double Function(int weekday, int week) value) =>
        <LogicalDate, double>{
          for (var i = 0; i < count * 7; i++)
            dec(6).addDays(i): value(dec(6).addDays(i).weekday, i ~/ 7),
        };

    test('names a weekday that stands out, in the order of the week', () {
      final profile = WeekdayProfile.of(
        weeks(8, (day, week) => day == DateTime.friday ? 0.2 : 0.8 + (week % 3) * 0.05),
      );
      expect(profile.buckets.first.weekday, DateTime.sunday);
      expect(profile.buckets.last.weekday, DateTime.saturday);
      expect(profile.weakest!.weekday, DateTime.friday);
      expect(profile.weakest!.mean, closeTo(0.2, 1e-9));
      expect(profile.strongest, isNull);
    });

    test('three weeks name nothing, two show nothing', () {
      double value(int day, int week) => day == DateTime.friday ? 0 : 1;
      expect(WeekdayProfile.of(weeks(3, value)).weakest, isNull);
      expect(WeekdayProfile.of(weeks(3, value)).isReady, isTrue);
      expect(WeekdayProfile.of(weeks(2, value)).isReady, isFalse);
      expect(WeekdayProfile.of(const <LogicalDate, double>{}).isReady, isFalse);
    });

    test('the same every day finds nothing', () {
      final profile = WeekdayProfile.of(weeks(12, (_, week) => (week % 4) / 4));
      expect(profile.strongest, isNull);
      expect(profile.weakest, isNull);
    });
  });

  group('hour profile', () {
    TrackerHistory sessions(List<(DateTime, DateTime)> ranges) {
      final t = trackerWith(type: FieldType.timeRange);
      const rule = LogicalDay();
      return TrackerHistory(
        tracker: t,
        entries: <Entry>[
          for (final (start, end) in ranges)
            logOn(t, rule.dateOf(start), TimeRangeValue(start: start, end: end)),
        ],
      );
    }

    test('shares a session among its hours and finds the peak across midnight', () {
      final h = sessions(<(DateTime, DateTime)>[
        for (var d = 1; d <= 10; d++)
          (DateTime(2026, 12, d, 22, 30), DateTime(2026, 12, d + 1, 0, 15)),
      ]);
      final profile = HourProfile.of(
        <TrackerHistory>[h],
        DateSpan(dec(1), dec(12)),
        const LogicalDay(),
      );
      expect(profile.source, HourSource.sessions);
      expect(profile.weights[22], 300);
      expect(profile.weights[23], 600);
      expect(profile.weights[0], 150);
      expect(profile.peak!.share, closeTo(1, 1e-9));
      expect(profile.peak!.from, 22);
      expect(profile.peak!.to, 1);
    });

    test('nine entries, or ten on six days, are too few', () {
      final h = sessions(<(DateTime, DateTime)>[
        for (var i = 0; i < 12; i++)
          (DateTime(2026, 12, 1 + i % 6, 8 + i), DateTime(2026, 12, 1 + i % 6, 9 + i)),
      ]);
      final profile = HourProfile.of(
        <TrackerHistory>[h],
        DateSpan(dec(1), dec(12)),
        const LogicalDay(),
      );
      expect(profile.isReady, isFalse);
      expect(profile.peak, isNull);
    });

    test('entries logged later than their day say nothing about the hour', () {
      final t = trackerWith();
      final h = TrackerHistory(
        tracker: t,
        entries: <Entry>[
          logOn(
            t,
            dec(3),
            const DurationValue(Duration(hours: 1)),
            loggedAt: DateTime(2026, 12, 3, 9),
          ),
          logOn(
            t,
            dec(3),
            const DurationValue(Duration(hours: 1)),
            loggedAt: DateTime(2026, 12, 5, 9),
          ),
          // After midnight, before 5: still the day before.
          logOn(
            t,
            dec(3),
            const DurationValue(Duration(hours: 1)),
            loggedAt: DateTime(2026, 12, 4, 2),
          ),
        ],
      );
      final profile = HourProfile.of(
        <TrackerHistory>[h],
        DateSpan(dec(1), dec(12)),
        const LogicalDay(),
      );
      expect(profile.count, 2);
      expect(profile.weights[9], 1);
      expect(profile.weights[2], 1);
    });

    test('adds up to the real length on both days the clock changes', () {
      if (!canSetTimeZone) return;
      setTimeZone('EST5EDT,M3.2.0,M11.1.0');
      addTearDown(() => setTimeZone('UTC'));
      for (final (start, hours) in <(DateTime, int)>[
        (DateTime(2026, 3, 8, 0), 6),
        (DateTime(2026, 11, 1, 0), 6),
      ]) {
        final h = sessions(<(DateTime, DateTime)>[(start, start.add(Duration(hours: hours)))]);
        final profile = HourProfile.of(
          <TrackerHistory>[h],
          DateSpan(LogicalDate(2026, 1, 1), LogicalDate(2026, 12, 31)),
          const LogicalDay(),
        );
        expect(profile.weights.reduce((a, b) => a + b), hours * 60);
      }
    });
  });

  group('relations', () {
    // A repeatable, uneven sequence.
    List<int> noise(int count, int seed) {
      var state = seed;
      return <int>[
        for (var i = 0; i < count; i++) (state = (state * 1103515245 + 12345) % 2147483648) >> 16,
      ];
    }

    TrackerHistory series(String id, List<int?> values) {
      final t = trackerWith(id: id, goal: const Goal.none(), from: LogicalDate(2026, 9, 1));
      return TrackerHistory(
        tracker: t,
        entries: <Entry>[
          for (final (i, value) in values.indexed)
            if (value != null) minutesOn(t, LogicalDate(2026, 9, 1).addDays(i), value),
        ],
      );
    }

    final today = LogicalDate(2026, 9, 1).addDays(60);

    test('finds two that move together on the same day', () {
      final a = <int>[for (final v in noise(60, 7)) 20 + v % 60];
      final b = <int>[for (final (i, v) in noise(60, 99).indexed) a[i] + v % 15];
      final found = Relations.find(<TrackerHistory>[series('a', a), series('b', b)], today);
      expect(found, hasLength(1));
      expect(found.single.lag, RelationLag.sameDay);
      expect(found.single.isPositive, isTrue);
      expect(found.single.strength, RelationStrength.strong);
      expect(found.single.pairs, 60);
      expect(found.single.split.high, greaterThan(found.single.split.low));
    });

    test('finds the day after, in the right order', () {
      final a = <int>[for (final v in noise(60, 7)) 20 + v % 60];
      final b = <int>[10, for (var i = 1; i < 60; i++) 100 - a[i - 1]];
      final found = Relations.find(<TrackerHistory>[series('a', a), series('b', b)], today).single;
      expect(found.lag, RelationLag.nextDay);
      expect((found.firstId, found.secondId), ('a', 'b'));
      expect(found.isPositive, isFalse);
    });

    test('twenty days are too few', () {
      final a = <int>[for (final v in noise(20, 7)) 20 + v % 60];
      expect(Relations.find(<TrackerHistory>[series('a', a), series('b', a)], today), isEmpty);
    });

    test('two that only grow over the months are not tied together', () {
      final a = <int>[for (final (i, v) in noise(60, 3).indexed) 10 + 2 * i + v % 30];
      final b = <int>[for (final (i, v) in noise(60, 1234).indexed) 5 + 3 * i + v % 40];
      expect(Relations.find(<TrackerHistory>[series('a', a), series('b', b)], today), isEmpty);
    });

    test('unrelated trackers: hardly any relation among 45 pairs', () {
      final histories = <TrackerHistory>[
        for (var k = 0; k < 10; k++)
          series('t$k', <int>[for (final v in noise(60, 1000 + k * 7919)) v % 97]),
      ];
      expect(Relations.find(histories, today).length, lessThanOrEqualTo(1));
    });

    test('a week without logging does not tie trackers together', () {
      // Ticked on alternating patterns, with twenty empty days in the middle.
      TrackerHistory ticks(String id, bool Function(int day) done) {
        final t = trackerWith(id: id, type: FieldType.yesNo, from: LogicalDate(2026, 9, 1));
        return TrackerHistory(
          tracker: t,
          entries: <Entry>[
            for (var i = 0; i < 60; i++)
              if ((i < 20 || i >= 40) && done(i))
                logOn(t, LogicalDate(2026, 9, 1).addDays(i), const YesNoValue(true)),
          ],
        );
      }

      final found = Relations.find(<TrackerHistory>[
        ticks('a', (i) => i % 2 == 0 || i % 5 == 0),
        ticks('b', (i) => i % 3 != 0 || i.isEven),
        ticks('c', (_) => true),
      ], today);
      expect(found.where((r) => r.firstId == 'c' || r.secondId == 'c'), isEmpty);
    });
  });

  group('comparison', () {
    test('two weeks by hand, with a goal that changed between them', () {
      final before = trackerWith();
      final after = before.copyWith(
        goal: const Goal.atLeast(7200),
        history: <ConfigRevision>[
          before.history.single,
          ConfigRevision(
            effectiveFrom: dec(13),
            config: before.copyWith(goal: const Goal.atLeast(7200)).currentConfig(dayStartHour: 5),
          ),
        ],
      );
      final old = before.currentConfig(dayStartHour: 5);
      final h = TrackerHistory(
        tracker: after,
        entries: <Entry>[
          for (var d = 6; d <= 9; d++) minutesOn(after, dec(d), 60, snapshot: old),
          for (var d = 13; d <= 16; d++) minutesOn(after, dec(d), 60),
        ],
      );
      final c = PeriodComparison.of(
        <TrackerHistory>[h],
        from: DateSpan(dec(6), dec(12)),
        to: DateSpan(dec(13), dec(19)),
        today: dec(20),
      )!;
      final change = c.trackers.single;
      // Four of seven days met; then four of seven days at half.
      expect(c.from.adherence, closeTo(4 / 7, 1e-9));
      expect(c.to.adherence, closeTo(2 / 7, 1e-9));
      expect(change.adherence, closeTo(-2 / 7, 1e-9));
      expect((change.from.met, change.to.met), (4, 0));
      expect(change.daily, 0);
      expect(change.goalChanged, isTrue);
      expect(c.sameLength, isTrue);
    });

    test('a period still ahead cannot be compared; empty data gives no figures', () {
      final spans = (DateSpan(dec(6), dec(12)), DateSpan(dec(13), dec(19)));
      expect(
        PeriodComparison.of(const <TrackerHistory>[], from: spans.$1, to: spans.$2, today: dec(9)),
        isNull,
      );
      final empty = PeriodComparison.of(
        const <TrackerHistory>[],
        from: spans.$1,
        to: spans.$2,
        today: dec(30),
      )!;
      expect(empty.adherence, isNull);
      expect(empty.trackers, isEmpty);
    });
  });

  group('trend', () {
    List<WeekPoint> points(List<double?> values) => <WeekPoint>[
      for (final (i, v) in values.indexed)
        WeekPoint(week: DateSpan.weekOf(dec(6).addDays(7 * i)), value: v),
    ];

    test('a steady climb is up, by the median slope', () {
      final trend = Trend.ofWeeks(points(<double?>[0.4, 0.45, 0.5, 0.55, 0.6, 0.65, 0.7]));
      expect(trend.direction, TrendDirection.up);
      expect(trend.change, closeTo(0.3, 1e-9));
    });

    test('ups and downs are steady, five weeks are too few', () {
      expect(
        Trend.ofWeeks(points(<double?>[0.5, 0.8, 0.4, 0.9, 0.5, 0.7])).direction,
        TrendDirection.steady,
      );
      final few = Trend.ofWeeks(points(<double?>[0.1, null, 0.3, 0.5, 0.7, 0.9]));
      expect(few.direction, isNull);
      expect(few.known, 5);
    });

    test('the week in progress is left out', () {
      final h = minutes(<int, int>{for (var d = 1; d <= 9; d++) d: 60});
      final trend = Trend.of(<TrackerScorer>[h.scorer], dec(9));
      expect(trend.weeks.last.week.last, dec(5));
      expect(trend.weeks.last.value, 1);
      expect(trend.weeks.first.value, isNull);
    });
  });

  group('tasks', () {
    const rule = LogicalDay();
    Task task(
      String id, {
      int? work,
      TaskDate? deadline,
      DateTime? doneAt,
      Duration? estimate,
      DateTime? deletedAt,
    }) => Task(
      id: id,
      title: id,
      workDate: work == null ? null : TaskDate(dec(work)),
      deadline: deadline,
      estimate: estimate,
      completion: doneAt == null ? null : TaskCompletion(at: doneAt, day: rule.dateOf(doneAt)),
      createdAt: fixtureInstant,
      updatedAt: fixtureInstant,
      deletedAt: deletedAt,
    );
    TaskSession session(String taskId, int minutes) => TaskSession(
      id: 's$taskId$minutes',
      taskId: taskId,
      day: dec(7),
      startedAt: DateTime(2026, 12, 7, 9),
      endedAt: DateTime(2026, 12, 7, 9, minutes),
      elapsed: Duration(minutes: minutes),
      createdAt: fixtureInstant,
      updatedAt: fixtureInstant,
    );

    test('plan, deadlines and estimates of a week by hand', () {
      final insight = TaskInsight.of(
        <Task>[
          task(
            'onTime',
            work: 7,
            doneAt: DateTime(2026, 12, 7, 20),
            estimate: const Duration(hours: 1),
          ),
          // Finished at 3 in the morning: still the 8th.
          task('late', work: 8, doneAt: DateTime(2026, 12, 9, 3)),
          task('nextDay', work: 8, doneAt: DateTime(2026, 12, 9, 10)),
          task('open', work: 9),
          task(
            'kept',
            deadline: TaskDate(dec(10), minutes: 600),
            doneAt: DateTime(2026, 12, 10, 9, 59),
          ),
          task(
            'missed',
            deadline: TaskDate(dec(10), minutes: 600),
            doneAt: DateTime(2026, 12, 10, 11),
          ),
          task('passed', deadline: TaskDate(dec(11))),
          task('gone', work: 7, deletedAt: fixtureInstant),
        ],
        <TaskSession>[session('onTime', 50), session('onTime', 40)],
        DateSpan(dec(6), dec(12)),
        now: DateTime(2026, 12, 13, 12),
        rule: rule,
      )!;
      expect(insight.planned, 4);
      expect(insight.finishedOnDay, 2);
      // Days: 1, 1/2, 0.
      expect(insight.adherence, closeTo(0.5, 1e-9));
      expect(insight.slipped.map((t) => t.id), <String>['nextDay', 'open']);
      expect(insight.finished, hasLength(5));
      expect(insight.deadlinesKept.map((t) => t.id), <String>['kept']);
      expect(insight.deadlinesMissed.map((t) => t.id), <String>['missed', 'passed']);
      expect(insight.accuracy!.ratio, 1.5);
    });

    test('a deadline later today is not judged yet, and no tasks say nothing', () {
      final insight = TaskInsight.of(
        <Task>[task('today', work: 10, deadline: TaskDate(dec(10), minutes: 1200))],
        const <TaskSession>[],
        DateSpan(dec(6), dec(12)),
        now: DateTime(2026, 12, 10, 12),
        rule: rule,
      )!;
      expect(insight.deadlines, 0);
      expect(insight.slipped, isEmpty);
      expect(insight.span.last, dec(10));
      final none = TaskInsight.of(
        const <Task>[],
        const <TaskSession>[],
        DateSpan(dec(6), dec(12)),
        now: DateTime(2026, 12, 10, 12),
        rule: rule,
      )!;
      expect(none.isEmpty, isTrue);
      expect(none.adherence, isNull);
      expect(none.accuracy, isNull);
    });
  });
}
