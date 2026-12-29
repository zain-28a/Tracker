import 'dart:convert';

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/models/json.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

LogicalDate d(String text) => LogicalDate.parse(text);

List<String> list(Recurrence rule, String start, String from, String to) =>
    rule.occurrences(d(start), from: d(from), to: d(to)).map((date) => '$date').toList();

// December 2026: the 6th, 13th, 20th and 27th are Sundays.
void main() {
  const daily = Recurrence(unit: RecurrenceUnit.day);
  const weekly = Recurrence(unit: RecurrenceUnit.week);
  const monthly = Recurrence(unit: RecurrenceUnit.month);
  const yearly = Recurrence(unit: RecurrenceUnit.year);

  group('days', () {
    test('both ends of the window are included', () {
      expect(list(daily, '2026-12-01', '2026-12-30', '2027-01-01'), <String>[
        '2026-12-30',
        '2026-12-31',
        '2027-01-01',
      ]);
    });

    test('an interval is counted from the start, not from the window', () {
      const rule = Recurrence(unit: RecurrenceUnit.day, interval: 3);
      expect(list(rule, '2026-12-01', '2026-12-05', '2026-12-11'), <String>[
        '2026-12-07',
        '2026-12-10',
      ]);
    });

    test('nothing falls before the start, and a reversed window is empty', () {
      expect(list(daily, '2026-12-10', '2026-12-01', '2026-12-10'), <String>['2026-12-10']);
      expect(list(daily, '2026-12-10', '2026-12-20', '2026-12-12'), isEmpty);
    });
  });

  group('weeks', () {
    test('no weekdays means the weekday of the start', () {
      expect(list(weekly, '2026-12-02', '2026-12-01', '2026-12-20'), <String>[
        '2026-12-02',
        '2026-12-09',
        '2026-12-16',
      ]);
    });

    test('chosen weekdays, starting in the middle of a week', () {
      const rule = Recurrence(
        unit: RecurrenceUnit.week,
        weekdays: <int>{DateTime.thursday, DateTime.sunday, DateTime.tuesday},
      );
      expect(list(rule, '2026-12-09', '2026-12-01', '2026-12-17'), <String>[
        '2026-12-10',
        '2026-12-13',
        '2026-12-15',
        '2026-12-17',
      ]);
    });

    test('every second week counts weeks from Sunday', () {
      const rule = Recurrence(
        unit: RecurrenceUnit.week,
        interval: 2,
        weekdays: <int>{DateTime.sunday, DateTime.saturday},
      );
      // The first week runs from Sunday the 6th to Saturday the 12th.
      expect(list(rule, '2026-12-09', '2026-12-01', '2026-12-31'), <String>[
        '2026-12-12',
        '2026-12-20',
        '2026-12-26',
      ]);
    });
  });

  group('months and years', () {
    test('a short month uses its last day and the next one recovers', () {
      expect(list(monthly, '2027-01-31', '2027-01-01', '2027-05-31'), <String>[
        '2027-01-31',
        '2027-02-28',
        '2027-03-31',
        '2027-04-30',
        '2027-05-31',
      ]);
    });

    test('an interval crosses the year', () {
      const rule = Recurrence(unit: RecurrenceUnit.month, interval: 3);
      expect(list(rule, '2026-11-30', '2026-12-01', '2027-09-01'), <String>[
        '2027-02-28',
        '2027-05-30',
        '2027-08-30',
      ]);
    });

    test('29 February', () {
      expect(list(yearly, '2028-02-29', '2028-01-01', '2032-12-31'), <String>[
        '2028-02-29',
        '2029-02-28',
        '2030-02-28',
        '2031-02-28',
        '2032-02-29',
      ]);
    });
  });

  group('the end', () {
    test('until is included', () {
      final rule = daily.copyWith(until: d('2026-12-03'));
      expect(list(rule, '2026-12-01', '2026-12-02', '2026-12-31'), <String>[
        '2026-12-02',
        '2026-12-03',
      ]);
      expect(rule.next(d('2026-12-01'), d('2026-12-03')), isNull);
    });

    test('count counts from the start of the series, wherever the window is', () {
      final rule = weekly.copyWith(count: 3, weekdays: <int>{DateTime.monday, DateTime.friday});
      expect(list(rule, '2026-12-02', '2026-12-05', '2026-12-31'), <String>[
        '2026-12-07',
        '2026-12-11',
      ]);
    });

    test('a start whose weekday is not chosen takes nothing from the count', () {
      final rule = weekly.copyWith(count: 2, weekdays: <int>{DateTime.tuesday});
      // Wednesday the 2nd.
      expect(list(rule, '2026-12-02', '2026-12-01', '2027-02-01'), <String>[
        '2026-12-08',
        '2026-12-15',
      ]);
      expect(rule.countBefore(d('2026-12-02'), d('2026-12-08')), 0);
    });

    test('with both, the first to come ends it', () {
      final rule = daily.copyWith(count: 5, until: d('2026-12-02'));
      expect(list(rule, '2026-12-01', '2026-12-01', '2026-12-31'), hasLength(2));
      expect(rule.countBefore(d('2026-12-01'), d('2026-12-31')), 2);
    });

    test('countBefore splits a series', () {
      final rule = daily.copyWith(count: 5);
      expect(rule.countBefore(d('2026-12-01'), d('2026-12-01')), 0);
      expect(rule.countBefore(d('2026-12-01'), d('2026-12-04')), 3);
      expect(rule.countBefore(d('2026-12-01'), d('2026-12-31')), 5);
    });
  });

  group('next', () {
    test('is strictly after, and is the first one when asked from before the start', () {
      expect('${daily.next(d('2026-12-01'), d('2026-12-01'))}', '2026-12-02');
      expect('${daily.next(d('2026-12-10'), d('2026-01-01'))}', '2026-12-10');
      expect('${monthly.next(d('2027-01-31'), d('2027-02-28'))}', '2027-03-31');
    });

    test('decades away it agrees with walking there', () {
      const rule = Recurrence(
        unit: RecurrenceUnit.week,
        interval: 3,
        weekdays: <int>{DateTime.monday, DateTime.wednesday},
      );
      final start = d('2026-12-01');
      var date = start;
      for (var i = 0; i < 500; i++) {
        date = rule.next(start, date)!;
      }
      expect(rule.countBefore(start, date), 499);
      expect(rule.includes(start, date), isTrue);
      expect(rule.includes(start, date.next), isFalse);
    });

    test('the widest interval does not overflow', () {
      const rule = Recurrence(unit: RecurrenceUnit.year, interval: Recurrence.maxInterval);
      expect('${rule.next(d('2026-12-01'), d('2026-12-01'))}', '3025-12-01');
    });
  });

  group('value', () {
    test('JSON round trip', () {
      final rules = <Recurrence>[
        daily,
        Recurrence(
          unit: RecurrenceUnit.week,
          interval: 2,
          weekdays: const <int>{7, 1},
          until: d('2027-01-01'),
        ),
        const Recurrence(unit: RecurrenceUnit.month, count: 4),
      ];
      for (final rule in rules) {
        final json = jsonDecode(jsonEncode(rule.toJson())) as Map<String, Object?>;
        expect(Recurrence.fromJson(json), rule);
        expect(Recurrence.fromJson(json).hashCode, rule.hashCode);
      }
    });

    test('bad JSON is refused with the path', () {
      for (final json in <Map<String, Object?>>[
        <String, Object?>{},
        <String, Object?>{'unit': 'fortnight'},
        <String, Object?>{'unit': 'day', 'interval': 0},
        <String, Object?>{'unit': 'day', 'count': 0},
        <String, Object?>{
          'unit': 'week',
          'weekdays': <int>[8],
        },
      ]) {
        expect(() => Recurrence.fromJson(json), throwsA(isA<ModelFormatException>()));
      }
    });

    test('shiftedDays moves the same dates', () {
      final rule = weekly.copyWith(weekdays: <int>{1, 4}, until: d('2026-12-31'));
      for (final days in <int>[-1, 1]) {
        final shifted = rule.shiftedDays(days);
        final start = d('2026-12-07');
        expect(
          shifted.occurrences(start.addDays(days), from: start.addDays(-9), to: d('2027-02-01')),
          rule
              .occurrences(start, from: start, to: d('2027-02-01'))
              .map((date) => date.addDays(days)),
        );
      }
      expect(rule.shiftedDays(-1).weekdays, <int>{7, 3});
    });

    test('copyWith clears an end with null', () {
      final rule = daily.copyWith(count: 3);
      expect(rule.isEndless, isFalse);
      expect(rule.copyWith(count: null), daily);
    });
  });
}
