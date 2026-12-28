import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

// December 2026: the 1st is a Tuesday; the 7th, 14th, 21st and 28th are Mondays.
// These cases are laid out on Monday weeks, so the helper pins that. The app's
// own default, Sunday, has its own test below.

TrackerScorer scorer(Tracker tracker, [List<Entry> entries = const <Entry>[]]) =>
    TrackerScorer(tracker: tracker, entries: entries, weekStart: DateTime.monday);

void main() {
  group('daily schedule', () {
    test('every day from the first revision is scheduled; earlier days are not', () {
      final s = scorer(trackerWith(from: dec(3)));
      expect(s.on(dec(2)).state, DayState.untracked);
      expect(s.on(dec(3)).state, DayState.scheduled);
      expect(s.on(dec(20)).state, DayState.scheduled);
    });

    test('no schedule means every day when there is a goal', () {
      final t = trackerWith();
      expect(t.schedule, isNull);
      expect(scorer(t).on(dec(9)).isScheduled, isTrue);
    });

    test('a scheduled day with nothing logged scores 0', () {
      final result = scorer(trackerWith()).on(dec(4));
      expect(result.score, 0);
      expect(result.total, isNull);
      expect(result.hasData, isFalse);
    });

    test('an inverse goal with nothing logged also scores 0; a logged zero scores 1', () {
      final t = trackerWith(goal: const Goal.atMost(twoHours));
      expect(scorer(t).on(dec(4)).score, 0);
      expect(scorer(t, <Entry>[minutesOn(t, dec(4), 0)]).on(dec(4)).score, 1);
    });

    test('the owner’s phone limit: 3, 4 and 10 hours against 2', () {
      final t = trackerWith(goal: const Goal.atMost(twoHours));
      final s = scorer(t, <Entry>[
        minutesOn(t, dec(4), 180),
        minutesOn(t, dec(5), 240),
        minutesOn(t, dec(6), 600),
      ]);
      expect(s.on(dec(4)).score, closeTo(0.667, 0.0005));
      expect(s.on(dec(5)).score, 0.5);
      expect(s.on(dec(6)).score, closeTo(0.2, 1e-12));
    });

    test('entries of a day add up before scoring', () {
      final t = trackerWith(goal: const Goal.atLeast(3600));
      final s = scorer(t, <Entry>[minutesOn(t, dec(4), 20), minutesOn(t, dec(4), 25)]);
      expect(s.on(dec(4)).total, 45 * 60);
      expect(s.on(dec(4)).score, 0.75);
      expect(s.on(dec(4)).entryCount, 2);
    });
  });

  group('a tracker without a goal', () {
    test('is never scored and never scheduled', () {
      final t = trackerWith(goal: const Goal.none());
      final s = scorer(t, <Entry>[minutesOn(t, dec(4), 30)]);
      expect(s.on(dec(4)).state, DayState.untracked);
      expect(s.on(dec(4)).score, isNull);
      expect(s.on(dec(4)).total, 1800);
      expect(s.adherence(dec(1), dec(10)), isNull);
      expect(s.isDueOn(dec(4)), isFalse);
    });

    test('a yes/no tracker has the implicit goal', () {
      final t = trackerWith(type: FieldType.yesNo, goal: const Goal.none());
      final s = scorer(t, <Entry>[logOn(t, dec(4), const YesNoValue(true))]);
      expect(s.on(dec(4)).score, 1);
      expect(s.on(dec(5)).score, 0);
    });
  });

  group('weekdays schedule', () {
    final t = trackerWith(
      schedule: const Schedule.weekdays(<int>{
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      }),
    );

    test('only the chosen weekdays are scheduled', () {
      final s = scorer(t);
      expect(s.on(dec(7)).state, DayState.scheduled); // Monday
      expect(s.on(dec(8)).state, DayState.unscheduled); // Tuesday
      expect(s.on(dec(9)).state, DayState.scheduled); // Wednesday
      expect(s.on(dec(12)).state, DayState.unscheduled); // Saturday
    });

    test('something logged on an off day is kept but does not enter adherence', () {
      final s = scorer(t, <Entry>[minutesOn(t, dec(8), 60), minutesOn(t, dec(7), 60)]);
      expect(s.on(dec(8)).state, DayState.unscheduled);
      expect(s.on(dec(8)).score, isNull);
      expect(s.on(dec(8)).rawScore, 1);
      expect(s.adherence(dec(7), dec(8)), 1);
    });
  });

  group('every N days', () {
    final t = trackerWith(schedule: Schedule.everyNDays(3, anchor: dec(2)));

    test('the anchor and every third day after it are scheduled', () {
      final s = scorer(t);
      final scheduled = <int>[
        for (var d = 1; d <= 12; d++)
          if (s.on(dec(d)).isScheduled) d,
      ];
      expect(scheduled, <int>[2, 5, 8, 11]);
    });

    test('an interval of one is every day from the anchor', () {
      final s = scorer(trackerWith(schedule: Schedule.everyNDays(1, anchor: dec(4))));
      expect(s.on(dec(3)).isScheduled, isFalse);
      expect(s.on(dec(4)).isScheduled, isTrue);
      expect(s.on(dec(5)).isScheduled, isTrue);
    });
  });

  group('N times per week', () {
    final t = trackerWith(schedule: const Schedule.timesPerWeek(3));
    List<int> scheduledIn(TrackerScorer s) => <int>[
      for (var d = 7; d <= 13; d++)
        if (s.on(dec(d)).isScheduled) d,
    ];

    test('an empty week puts the misses on its last three days', () {
      final s = scorer(t);
      expect(scheduledIn(s), <int>[11, 12, 13]);
      expect(s.on(dec(7)).state, DayState.unscheduled);
      expect(s.on(dec(13)).score, 0);
      final week = s.weekProgress(dec(9))!;
      expect(week.firstDay, dec(7));
      expect(week.target, 3);
      expect(week.done, 0);
      expect(week.score, 0);
      expect(s.adherence(dec(7), dec(13)), 0);
    });

    test('three met days fill the week whichever days they are', () {
      final s = scorer(t, <Entry>[
        minutesOn(t, dec(7), 60),
        minutesOn(t, dec(9), 60),
        minutesOn(t, dec(10), 90),
      ]);
      expect(scheduledIn(s), <int>[7, 9, 10]);
      expect(s.weekProgress(dec(13))!.score, 1);
      expect(s.weekProgress(dec(13))!.isOpen, isFalse);
      expect(s.adherence(dec(7), dec(13)), 1);
    });

    test('two of three: the miss lands on the last empty day and the week scores 2/3', () {
      final s = scorer(t, <Entry>[minutesOn(t, dec(7), 60), minutesOn(t, dec(8), 60)]);
      expect(scheduledIn(s), <int>[7, 8, 13]);
      expect(s.on(dec(13)).score, 0);
      expect(s.on(dec(12)).state, DayState.unscheduled);
      expect(s.weekProgress(dec(7))!.score, closeTo(2 / 3, 1e-12));
      expect(s.adherence(dec(7), dec(13)), closeTo(2 / 3, 1e-12));
    });

    test('a partial day counts with its partial score', () {
      final s = scorer(t, <Entry>[
        minutesOn(t, dec(7), 60),
        minutesOn(t, dec(8), 30),
        minutesOn(t, dec(9), 60),
      ]);
      expect(scheduledIn(s), <int>[7, 8, 9]);
      final week = s.weekProgress(dec(7))!;
      expect(week.done, 2);
      expect(week.score, closeTo(2.5 / 3, 1e-12));
      expect(week.isOpen, isTrue);
    });

    test('extra days are a bonus: the best three count', () {
      final s = scorer(t, <Entry>[
        minutesOn(t, dec(7), 30), // partial
        minutesOn(t, dec(8), 60),
        minutesOn(t, dec(10), 60),
        minutesOn(t, dec(12), 60),
      ]);
      expect(scheduledIn(s), <int>[8, 10, 12]);
      expect(s.on(dec(7)).state, DayState.unscheduled);
      expect(s.weekProgress(dec(7))!.score, 1);
      expect(s.weekProgress(dec(7))!.done, 3);
    });

    test('skipped days leave the week and the target is pro-rated', () {
      // 5 candidate days: round(3 × 5 / 7) = 2.
      final s = scorer(t, <Entry>[skipOn(t, dec(12)), skipOn(t, dec(13))]);
      expect(s.weekProgress(dec(7))!.target, 2);
      expect(scheduledIn(s), <int>[10, 11]);
      expect(s.on(dec(12)).state, DayState.skipped);
    });

    test('a tracker that begins mid-week owes a pro-rated share', () {
      // Begins on Friday: 3 candidate days, round(3 × 3 / 7) = 1.
      final late = trackerWith(schedule: const Schedule.timesPerWeek(3), from: dec(11));
      final s = scorer(late);
      expect(s.weekProgress(dec(11))!.target, 1);
      expect(scheduledIn(s), <int>[13]);
      expect(s.on(dec(9)).state, DayState.untracked);
    });

    test('seven times a week behaves as daily', () {
      final s = scorer(trackerWith(schedule: const Schedule.timesPerWeek(7)));
      expect(scheduledIn(s), <int>[7, 8, 9, 10, 11, 12, 13]);
    });

    test('isDueOn: open while the week needs more, closed once it is full', () {
      expect(scorer(t).isDueOn(dec(7)), isTrue);
      final full = scorer(t, <Entry>[
        minutesOn(t, dec(7), 60),
        minutesOn(t, dec(8), 60),
        minutesOn(t, dec(9), 60),
      ]);
      expect(full.isDueOn(dec(10)), isFalse);
      expect(full.isDueOn(dec(14)), isTrue); // a new week
    });

    test('isDueOn is false on a day already met', () {
      final s = scorer(t, <Entry>[minutesOn(t, dec(7), 60)]);
      expect(s.isDueOn(dec(7)), isFalse);
      expect(s.isDueOn(dec(8)), isTrue);
    });

    test('by default the week runs from Sunday to Saturday', () {
      final s = TrackerScorer(tracker: t, entries: const <Entry>[]);
      expect(s.weekStartOf(dec(6)), dec(6)); // a Sunday
      expect(s.weekStartOf(dec(12)), dec(6)); // the Saturday after
      expect(s.weekStartOf(dec(13)), dec(13));
      expect(scheduledIn(s), <int>[10, 11, 12]);
    });

    test('the week can start on another day', () {
      final s = TrackerScorer(tracker: t, entries: const <Entry>[], weekStart: DateTime.saturday);
      expect(s.weekStartOf(dec(9)), dec(5));
      expect(s.weekStartOf(dec(5)), dec(5));
      expect(s.weekStartOf(dec(11)), dec(5));
      expect(s.weekProgress(dec(9))!.firstDay, dec(5));
    });

    test('weekProgress is null for other schedules', () {
      expect(scorer(trackerWith()).weekProgress(dec(9)), isNull);
    });
  });

  group('skipped days', () {
    final t = trackerWith();

    test('a skipped day has no score, even with something logged', () {
      final s = scorer(t, <Entry>[minutesOn(t, dec(4), 10), skipOn(t, dec(4))]);
      expect(s.on(dec(4)).state, DayState.skipped);
      expect(s.on(dec(4)).score, isNull);
      expect(s.isSkipped(dec(4)), isTrue);
      expect(s.isDueOn(dec(4)), isFalse);
    });

    test('a skipped day is left out of the average', () {
      final s = scorer(t, <Entry>[minutesOn(t, dec(3), 60), skipOn(t, dec(4))]);
      expect(s.adherence(dec(3), dec(4)), 1);
    });

    test('a deleted skip marker no longer skips', () {
      final marker = skipOn(t, dec(4)).copyWith(deletedAt: fixtureInstant);
      expect(scorer(t, <Entry>[marker]).on(dec(4)).state, DayState.scheduled);
    });
  });

  group('streak', () {
    final t = trackerWith();
    List<Entry> met(Tracker tracker, Iterable<int> days) => <Entry>[
      for (final d in days) minutesOn(tracker, dec(d), 60),
    ];

    test('counts consecutive met days back from today', () {
      final s = scorer(t, met(t, <int>[1, 2, 3, 4, 5, 7, 8, 9, 10]));
      final streak = s.streak(dec(10));
      expect(streak.current, 4);
      expect(streak.longest, 5);
    });

    test('today does not break the streak while it is unmet', () {
      final s = scorer(t, met(t, <int>[7, 8, 9, 10]));
      expect(s.streak(dec(11)).current, 4);
    });

    test('today extends the streak once met', () {
      final s = scorer(t, met(t, <int>[7, 8, 9, 10, 11]));
      expect(s.streak(dec(11)).current, 5);
    });

    test('a missed day in the past breaks it', () {
      final s = scorer(t, met(t, <int>[7, 8, 10]));
      expect(s.streak(dec(11)).current, 1);
      expect(s.streak(dec(11)).longest, 2);
    });

    test('a partial day breaks it: only a full score counts', () {
      final s = scorer(t, <Entry>[
        ...met(t, <int>[7, 8]),
        minutesOn(t, dec(9), 59),
        ...met(t, [10]),
      ]);
      expect(s.streak(dec(10)).current, 1);
    });

    test('skipped days are bridged and not counted', () {
      final s = scorer(t, <Entry>[
        ...met(t, <int>[7, 8, 10]),
        skipOn(t, dec(9)),
      ]);
      expect(s.streak(dec(10)).current, 3);
    });

    test('several skipped days in a row are bridged', () {
      final s = scorer(t, <Entry>[
        ...met(t, <int>[6, 10]),
        skipOn(t, dec(7)),
        skipOn(t, dec(8)),
        skipOn(t, dec(9)),
      ]);
      expect(s.streak(dec(10)).current, 2);
    });

    test('unscheduled days are bridged', () {
      final weekdays = trackerWith(
        schedule: const Schedule.weekdays(<int>{
          DateTime.monday,
          DateTime.wednesday,
          DateTime.friday,
        }),
      );
      final s = scorer(weekdays, met(weekdays, <int>[7, 9, 11, 14]));
      expect(s.streak(dec(15)).current, 4); // the 15th is a Tuesday: not scheduled
      expect(s.streak(dec(16)).current, 4); // the 16th is today and still open
      expect(s.streak(dec(17)).current, 0); // the 16th was missed
    });

    test('an N-per-week streak counts sessions across full weeks', () {
      final weekly = trackerWith(schedule: const Schedule.timesPerWeek(2), from: dec(7));
      final s = scorer(weekly, met(weekly, <int>[7, 9, 15, 20]));
      expect(s.streak(dec(20)).current, 4);
      final broken = scorer(weekly, met(weekly, <int>[7, 15, 20]));
      expect(broken.streak(dec(20)).current, 2); // the first week missed one
    });

    test('an inverse goal streaks on days within the limit', () {
      final phone = trackerWith(goal: const Goal.atMost(twoHours));
      final s = scorer(phone, <Entry>[
        minutesOn(phone, dec(7), 100),
        minutesOn(phone, dec(8), 120),
        minutesOn(phone, dec(9), 121),
        minutesOn(phone, dec(10), 0),
      ]);
      expect(s.streak(dec(8)).current, 2);
      expect(s.streak(dec(10)).current, 1);
    });

    test('a tracker with no history and no entries has no streak', () {
      final s = scorer(trackerWith(history: const <ConfigRevision>[]));
      expect(s.streak(dec(10)).current, 0);
      expect(s.streak(dec(10)).longest, 0);
      expect(s.firstDay, isNull);
    });
  });

  group('30-day rate', () {
    test('counts met days among the scheduled days of the window', () {
      final t = trackerWith(from: LogicalDate(2026, 11, 1));
      final days = <int>[for (var d = 1; d <= 30; d++) d]..removeWhere((d) => d % 8 == 0);
      final s = scorer(t, <Entry>[for (final d in days) minutesOn(t, dec(d), 60)]);
      final rate = s.rate(dec(30));
      expect(rate.windowDays, 30);
      expect(rate.scheduled, 30);
      expect(rate.met, 27); // 8, 16 and 24 missed
      expect(rate.fraction, 0.9);
    });

    test('skipped days and days before the tracker began are left out', () {
      final t = trackerWith(from: dec(21));
      final s = scorer(t, <Entry>[
        for (var d = 21; d <= 28; d++) minutesOn(t, dec(d), 60),
        skipOn(t, dec(29)),
      ]);
      final rate = s.rate(dec(30));
      expect(rate.scheduled, 9); // 21 to 30, less the skipped 29th
      expect(rate.met, 8);
    });

    test('has no fraction when nothing was scheduled', () {
      final rate = scorer(trackerWith(goal: const Goal.none())).rate(dec(30));
      expect(rate.scheduled, 0);
      expect(rate.fraction, isNull);
    });

    test('the window length can be changed', () {
      final t = trackerWith();
      final s = scorer(t, <Entry>[minutesOn(t, dec(10), 60)]);
      expect(s.rate(dec(10), days: 7).scheduled, 7);
      expect(s.rate(dec(10), days: 7).met, 1);
    });
  });

  group('history is immutable to configuration changes', () {
    const hour = 3600.0;
    ScoringConfig config(double goalHours) => ScoringConfig(
      primaryFieldId: 'f',
      primaryFieldType: FieldType.duration,
      goal: Goal.atLeast(goalHours * hour),
    );

    test('raising the goal from 8 to 10 does not rescore old days', () {
      final before = trackerWith(goal: const Goal.atLeast(8 * hour));
      final old = minutesOn(before, dec(3), 8 * 60);
      expect(scorer(before, <Entry>[old]).on(dec(3)).score, 1);

      // The goal is raised on the 10th.
      final after = before.copyWith(
        goal: const Goal.atLeast(10 * hour),
        history: <ConfigRevision>[
          ConfigRevision(effectiveFrom: dec(1), config: config(8)),
          ConfigRevision(effectiveFrom: dec(10), config: config(10)),
        ],
      );
      final recent = minutesOn(after, dec(10), 8 * 60);
      final s = scorer(after, <Entry>[old, recent]);
      expect(s.on(dec(3)).score, 1, reason: 'scored by its snapshot: 8 of 8');
      expect(s.on(dec(3)).config!.goal, const Goal.atLeast(8 * hour));
      expect(s.on(dec(10)).score, 0.8, reason: '8 of 10');
    });

    test('the snapshot wins even if the tracker’s history is rewritten', () {
      final before = trackerWith(goal: const Goal.atLeast(8 * hour));
      final old = minutesOn(before, dec(3), 8 * 60);
      final rewritten = before.copyWith(
        goal: const Goal.atLeast(10 * hour),
        history: <ConfigRevision>[ConfigRevision(effectiveFrom: dec(1), config: config(10))],
      );
      expect(scorer(rewritten, <Entry>[old]).on(dec(3)).score, 1);
    });

    test('days with no entry are scored by the revision of their time', () {
      final t = trackerWith(
        schedule: const Schedule.daily(),
        history: <ConfigRevision>[
          ConfigRevision(
            effectiveFrom: dec(1),
            config: const ScoringConfig(
              primaryFieldId: 'f',
              primaryFieldType: FieldType.duration,
              goal: Goal.atLeast(hour),
              schedule: Schedule.weekdays(<int>{DateTime.monday}),
            ),
          ),
          ConfigRevision(effectiveFrom: dec(14), config: config(1)),
        ],
      );
      final s = scorer(t);
      expect(s.on(dec(8)).state, DayState.unscheduled, reason: 'Tuesday under the old schedule');
      expect(s.on(dec(15)).state, DayState.scheduled, reason: 'Tuesday under the new one');
    });

    test('a change to an inverse goal leaves earlier days alone', () {
      final before = trackerWith(goal: const Goal.atLeast(hour));
      final old = minutesOn(before, dec(3), 180);
      final after = before.copyWith(goal: const Goal.atMost(twoHours));
      final s = scorer(after, <Entry>[old, minutesOn(after, dec(4), 180)]);
      expect(s.on(dec(3)).score, 1);
      expect(s.on(dec(4)).score, closeTo(2 / 3, 1e-12));
    });

    test('with several entries in a day, the latest snapshot scores the day', () {
      final t = trackerWith(goal: const Goal.atLeast(hour));
      final first = logOn(
        t,
        dec(3),
        const DurationValue(Duration(minutes: 30)),
        loggedAt: DateTime.utc(2026, 12, 3, 9),
      );
      final second = logOn(
        t,
        dec(3),
        const DurationValue(Duration(minutes: 30)),
        snapshot: config(2),
        loggedAt: DateTime.utc(2026, 12, 3, 18),
      );
      expect(scorer(t, <Entry>[second, first]).on(dec(3)).score, 0.5);
    });
  });

  group('archiving pauses the tracker', () {
    final config = trackerWith().currentConfig(dayStartHour: 5);
    final t = trackerWith(
      history: <ConfigRevision>[
        ConfigRevision(effectiveFrom: dec(1), config: config),
        ConfigRevision.paused(effectiveFrom: dec(10)),
        ConfigRevision(effectiveFrom: dec(15), config: config),
      ],
    );

    test('days in the pause are not scored', () {
      final s = scorer(t);
      expect(s.on(dec(9)).state, DayState.scheduled);
      expect(s.on(dec(10)).state, DayState.untracked);
      expect(s.on(dec(14)).state, DayState.untracked);
      expect(s.on(dec(15)).state, DayState.scheduled);
    });

    test('a streak passes over the pause', () {
      final s = scorer(t, <Entry>[
        minutesOn(t, dec(8), 60),
        minutesOn(t, dec(9), 60),
        minutesOn(t, dec(15), 60),
      ]);
      expect(s.streak(dec(15)).current, 3);
    });

    test('an entry logged before archiving on the same day still counts', () {
      final s = scorer(t, <Entry>[minutesOn(t, dec(10), 60)]);
      expect(s.on(dec(10)).score, 1);
    });
  });

  group('the 05:00 day boundary', () {
    const rule = LogicalDay();

    test('02:00 belongs to the previous day and 05:00 starts the next', () {
      expect(rule.dateOf(DateTime(2026, 12, 12, 2)), dec(11));
      expect(rule.dateOf(DateTime(2026, 12, 12, 4, 59, 59)), dec(11));
      expect(rule.dateOf(DateTime(2026, 12, 12, 5)), dec(12));
    });

    test('an entry at 02:00 scores the previous day', () {
      final t = trackerWith();
      final at = DateTime(2026, 12, 12, 2);
      final late = logOn(t, rule.dateOf(at), const DurationValue(Duration(hours: 1)), loggedAt: at);
      final s = scorer(t, <Entry>[late]);
      expect(s.on(dec(11)).score, 1);
      expect(s.on(dec(12)).score, 0);
    });

    test('entries either side of 05:00 fall on different days', () {
      final t = trackerWith();
      final before = DateTime(2026, 12, 12, 4, 30);
      final after = DateTime(2026, 12, 12, 5, 30);
      final s = scorer(t, <Entry>[
        logOn(t, rule.dateOf(before), const DurationValue(Duration(minutes: 30)), loggedAt: before),
        logOn(t, rule.dateOf(after), const DurationValue(Duration(minutes: 45)), loggedAt: after),
      ]);
      expect(s.on(dec(11)).total, 1800);
      expect(s.on(dec(12)).total, 2700);
    });

    test('an entry keeps its day when the day start hour changes later', () {
      final t = trackerWith();
      final at = DateTime(2026, 12, 12, 2);
      final entry = logOn(
        t,
        rule.dateOf(at),
        const DurationValue(Duration(hours: 1)),
        loggedAt: at,
      );
      // Under a midnight day start the same instant would be the 12th, but
      // the stored day does not move.
      expect(const LogicalDay(startHour: 0).dateOf(at), dec(12));
      expect(scorer(t, <Entry>[entry]).on(dec(11)).score, 1);
    });
  });

  test('entries of other trackers and deleted entries are ignored', () {
    final t = trackerWith();
    final other = trackerWith(id: 'other');
    final s = scorer(t, <Entry>[
      minutesOn(other, dec(4), 60),
      minutesOn(t, dec(4), 60).copyWith(deletedAt: fixtureInstant),
    ]);
    expect(s.on(dec(4)).score, 0);
    expect(s.entriesOn(dec(4)), isEmpty);
  });

  test('entriesOn lists a day’s entries in the order logged', () {
    final t = trackerWith();
    final a = logOn(
      t,
      dec(4),
      const DurationValue(Duration(minutes: 5)),
      loggedAt: DateTime.utc(2026, 12, 4, 18),
    );
    final b = logOn(
      t,
      dec(4),
      const DurationValue(Duration(minutes: 5)),
      loggedAt: DateTime.utc(2026, 12, 4, 9),
    );
    expect(scorer(t, <Entry>[a, b]).entriesOn(dec(4)), <Entry>[b, a]);
  });
}
