import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart';

TrackerScorer _scorer(Tracker tracker, [List<Entry> entries = const <Entry>[]]) =>
    TrackerScorer(tracker: tracker, entries: entries);

void main() {
  final monday = <int>{DateTime.monday};

  group('adherence of a day', () {
    test('is the plain mean of the trackers scheduled that day', () {
      final a = trackerWith(id: 'a');
      final b = trackerWith(id: 'b');
      final c = trackerWith(id: 'c', goal: const Goal.atMost(twoHours));
      final scorers = <TrackerScorer>[
        _scorer(a, <Entry>[minutesOn(a, dec(8), 60)]), // 1
        _scorer(b, <Entry>[minutesOn(b, dec(8), 30)]), // 0.5
        _scorer(c, <Entry>[minutesOn(c, dec(8), 240)]), // 0.5
      ];
      expect(Adherence.ofDay(scorers, dec(8)), closeTo(2 / 3, 1e-12));
      expect(Adherence.dayOf(scorers, dec(8)).scheduledCount, 3);
    });

    test('leaves out goal-less, unscheduled and skipped trackers', () {
      final a = trackerWith(id: 'a');
      final noGoal = trackerWith(id: 'n', goal: const Goal.none());
      final offDay = trackerWith(id: 'o', schedule: Schedule.weekdays(monday));
      final skipped = trackerWith(id: 's');
      final scorers = <TrackerScorer>[
        _scorer(a, <Entry>[minutesOn(a, dec(8), 60)]),
        _scorer(noGoal, <Entry>[minutesOn(noGoal, dec(8), 1)]),
        _scorer(offDay),
        _scorer(skipped, <Entry>[skipOn(skipped, dec(8))]),
      ];
      final day = Adherence.dayOf(scorers, dec(8)); // a Tuesday
      expect(day.value, 1);
      expect(day.scheduledCount, 1);
    });

    test('is null when no tracker is scheduled', () {
      expect(Adherence.ofDay(<TrackerScorer>[], dec(8)), isNull);
      final offDay = trackerWith(schedule: Schedule.weekdays(monday));
      expect(Adherence.ofDay(<TrackerScorer>[_scorer(offDay)], dec(8)), isNull);
    });

    test('every tracker weighs the same, whatever its unit', () {
      final hours = trackerWith(id: 'h', goal: const Goal.atLeast(8 * 3600));
      final pages = trackerWith(id: 'p', type: FieldType.number, goal: const Goal.atLeast(10));
      final scorers = <TrackerScorer>[
        _scorer(hours, <Entry>[minutesOn(hours, dec(8), 8 * 60)]),
        _scorer(pages, <Entry>[logOn(pages, dec(8), const NumberValue(5))]),
      ];
      expect(Adherence.ofDay(scorers, dec(8)), 0.75);
    });
  });

  group('adherence of a period', () {
    test('is the mean of the days, not of all the scores pooled', () {
      // Monday: only A is scheduled and met (1). Tuesday: A and B, both 0.
      final a = trackerWith(id: 'a');
      final b = trackerWith(id: 'b', schedule: const Schedule.weekdays(<int>{DateTime.tuesday}));
      final scorers = <TrackerScorer>[
        _scorer(a, <Entry>[minutesOn(a, dec(7), 60)]),
        _scorer(b),
      ];
      // Days: 1 and 0, so 0.5. Pooling the three scores would give 1/3.
      expect(Adherence.ofPeriod(scorers, dec(7), dec(8)), 0.5);
    });

    test('days with no scheduled tracker are left out', () {
      final t = trackerWith(schedule: Schedule.weekdays(monday));
      final scorers = <TrackerScorer>[
        _scorer(t, <Entry>[minutesOn(t, dec(7), 60), minutesOn(t, dec(14), 30)]),
      ];
      expect(Adherence.ofPeriod(scorers, dec(7), dec(14)), 0.75);
    });

    test('is null when no day has a scheduled tracker', () {
      final t = trackerWith(goal: const Goal.none());
      expect(Adherence.ofPeriod(<TrackerScorer>[_scorer(t)], dec(1), dec(30)), isNull);
    });

    test('a single day equals the adherence of that day', () {
      final t = trackerWith();
      final scorers = <TrackerScorer>[
        _scorer(t, <Entry>[minutesOn(t, dec(7), 45)]),
      ];
      expect(Adherence.ofPeriod(scorers, dec(7), dec(7)), Adherence.ofDay(scorers, dec(7)));
    });

    test('series has one value per day, nulls included', () {
      final t = trackerWith(schedule: Schedule.weekdays(monday));
      final series = Adherence.series(
        <TrackerScorer>[
          _scorer(t, <Entry>[minutesOn(t, dec(7), 60)]),
        ],
        dec(6),
        dec(8),
      );
      expect(series.map((d) => d.day), <LogicalDate>[dec(6), dec(7), dec(8)]);
      expect(series.map((d) => d.value), <double?>[null, 1, null]);
    });
  });

  group('adherence by category', () {
    final study = trackerWith(id: 'study', categoryId: 'mind');
    final read = trackerWith(id: 'read', categoryId: 'mind');
    final run = trackerWith(id: 'run', categoryId: 'body');
    final loose = trackerWith(id: 'loose');

    List<TrackerScorer> scorers() => <TrackerScorer>[
      _scorer(study, <Entry>[minutesOn(study, dec(7), 60)]),
      _scorer(read, <Entry>[minutesOn(read, dec(7), 30)]),
      _scorer(run),
      _scorer(loose, <Entry>[minutesOn(loose, dec(7), 60)]),
    ];

    test('groups trackers by category; null holds the uncategorised', () {
      final result = Adherence.byCategory(scorers(), dec(7), dec(7));
      expect(result, <String?, double>{'mind': 0.75, 'body': 0, null: 1});
    });

    test('a tracker pointing at a deleted category counts as uncategorised', () {
      final result = Adherence.byCategory(
        scorers(),
        dec(7),
        dec(7),
        knownCategoryIds: <String>{'mind'},
      );
      expect(result, <String?, double>{'mind': 0.75, null: 0.5});
    });

    test('a category with nothing scheduled is left out', () {
      final idle = trackerWith(id: 'idle', categoryId: 'rest', goal: const Goal.none());
      final result = Adherence.byCategory(<TrackerScorer>[_scorer(idle)], dec(7), dec(7));
      expect(result, isEmpty);
    });
  });
}
