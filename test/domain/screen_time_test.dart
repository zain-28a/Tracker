import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:disciline/domain/screen_time/screen_time.dart';
import 'package:flutter_test/flutter_test.dart';

const LogicalDay rule = LogicalDay();
DateTime at(int date, int hour, [int minute = 0]) => DateTime(2026, 12, date, hour, minute);
LogicalDate day(int date) => LogicalDate(2026, 12, date);

UsageEvent on(String app, DateTime t, [String screen = 'a']) =>
    UsageEvent(UsageKind.resumed, t, package: app, activity: screen);
UsageEvent off(String app, DateTime t, [String screen = 'a']) =>
    UsageEvent(UsageKind.left, t, package: app, activity: screen);

Map<LogicalDate, Map<String, Duration>> read(
  List<UsageEvent> events, {
  DateTime? now,
  Set<String> excluded = const <String>{},
}) => usageByDay(events, day: rule, now: now ?? at(20, 12), excluded: excluded);

void main() {
  group('time from events', () {
    test('a session across the start of a day is split', () {
      final result = read(<UsageEvent>[on('a', at(10, 4, 30)), off('a', at(10, 5, 20))]);
      expect(result[day(9)], <String, Duration>{'a': const Duration(minutes: 30)});
      expect(result[day(10)], <String, Duration>{'a': const Duration(minutes: 20)});
    });

    test('a missing pause ends when another app comes to the front', () {
      final result = read(<UsageEvent>[
        on('a', at(10, 9)),
        on('b', at(10, 10)),
        off('b', at(10, 11)),
      ]);
      expect(result[day(10)]!.values, everyElement(const Duration(hours: 1)));
      expect(result[day(10)], hasLength(2));
    });

    test('the screen going off ends it, and nothing counts until a resume', () {
      final result = read(<UsageEvent>[
        on('a', at(10, 9)),
        UsageEvent(UsageKind.away, at(10, 9, 10)),
        off('a', at(10, 12)),
      ]);
      expect(result[day(10)], <String, Duration>{'a': const Duration(minutes: 10)});
    });

    test('a screen of the same app that leaves late ends nothing', () {
      final result = read(<UsageEvent>[
        on('a', at(10, 9)),
        on('a', at(10, 9, 10), 'b'),
        off('a', at(10, 9, 11)),
        off('a', at(10, 9, 30), 'b'),
      ]);
      expect(result[day(10)], <String, Duration>{'a': const Duration(minutes: 30)});
    });

    test('what is open ends now; a restart forgets it', () {
      expect(read(<UsageEvent>[on('a', at(20, 11))])[day(20)], <String, Duration>{
        'a': const Duration(hours: 1),
      });
      expect(
        read(<UsageEvent>[on('a', at(10, 9)), UsageEvent(UsageKind.restarted, at(12, 9))]),
        isEmpty,
      );
    });

    test('the launcher takes the front and is not counted', () {
      final result = read(
        <UsageEvent>[on('a', at(10, 9)), on('home', at(10, 9, 5)), off('home', at(10, 10))],
        excluded: <String>{'home'},
      );
      expect(result[day(10)], <String, Duration>{'a': const Duration(minutes: 5)});
    });

    test('a day starts at the hour set', () {
      final result = usageByDay(
        <UsageEvent>[on('a', at(10, 1)), off('a', at(10, 2))],
        day: const LogicalDay(startHour: 0),
        now: at(11, 0),
      );
      expect(result.keys, <LogicalDate>[day(10)]);
    });
  });

  group('the limit', () {
    const hour = Duration(hours: 1);

    test('a change holds from today; earlier days keep theirs', () {
      var changes = withLimit(const <LimitChange>[], day(10), hour);
      changes = withLimit(changes, day(12), hour * 2);
      changes = withLimit(changes, day(12), hour * 3);
      expect(changes, hasLength(2));
      expect(limitOn(changes, day(9)), isNull);
      expect(limitOn(changes, day(11)), hour);
      expect(limitOn(changes, day(13)), hour * 3);
      expect(limitOn(withLimit(changes, day(14), null), day(14)), isNull);
    });

    test('scores as an upper limit does, and a day without one not at all', () {
      final scorer = screenScorer(<ScreenDay>[
        ScreenDay(day: day(10), total: hour, limit: hour * 2),
        ScreenDay(day: day(11), total: hour * 4, limit: hour * 2),
        ScreenDay(day: day(12), total: hour * 9),
      ])!;
      expect(Adherence.ofDay(<TrackerScorer>[scorer], day(10)), 1);
      expect(Adherence.ofDay(<TrackerScorer>[scorer], day(11)), 0.5);
      expect(Adherence.ofDay(<TrackerScorer>[scorer], day(12)), isNull);
      expect(Adherence.ofDay(<TrackerScorer>[scorer], day(13)), isNull);
      expect(Adherence.ofPeriod(<TrackerScorer>[scorer], day(1), day(20)), 0.75);
      final curve = dayCurve(<TrackerScorer>[scorer], day(11), logicalDay: rule, now: at(20, 0))!;
      expect(curve.map((p) => p.value), <double>[0.5, 0.5]);
    });

    test('no limit anywhere is no scorer', () {
      expect(screenScorer(<ScreenDay>[ScreenDay(day: day(10), total: hour)]), isNull);
    });
  });
}
