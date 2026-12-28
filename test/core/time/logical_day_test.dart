import 'dart:io';

import 'package:disciline/core/time/clock.dart';
import 'package:disciline/core/time/logical_day.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/time_zone.dart';

void main() {
  const day = LogicalDay();

  group('LogicalDate', () {
    test('rolls over months and years on the calendar', () {
      expect(LogicalDate(2026, 12, 31).next, LogicalDate(2027, 1, 1));
      expect(LogicalDate(2027, 1, 1).previous, LogicalDate(2026, 12, 31));
      expect(LogicalDate(2028, 2, 28).addDays(2), LogicalDate(2028, 3, 1));
      expect(LogicalDate(2026, 3, 1).addDays(-1), LogicalDate(2026, 2, 28));
    });

    test('compares, subtracts and exposes its parts', () {
      final a = LogicalDate(2026, 12, 28);
      final b = LogicalDate(2027, 1, 4);
      expect(a.isBefore(b), isTrue);
      expect(b.isAfter(a), isTrue);
      expect(b.differenceInDays(a), 7);
      expect(a.differenceInDays(b), -7);
      expect(a.compareTo(b), lessThan(0));
      expect(a.weekday, DateTime.monday);
      expect(a.key, 20261228);
      expect(<LogicalDate>{a, LogicalDate(2026, 12, 28)}, hasLength(1));
    });

    test('writes and parses the ISO form', () {
      final date = LogicalDate(2026, 3, 7);
      expect(date.toString(), '2026-03-07');
      expect(LogicalDate.parse('2026-03-07'), date);
      expect(() => LogicalDate.parse('2026-02-30'), throwsFormatException);
      expect(() => LogicalDate.parse('yesterday'), throwsFormatException);
    });
  });

  group('LogicalDay with the default start of 05:00', () {
    test('an instant after midnight and before 05:00 belongs to the previous date', () {
      expect(day.dateOf(DateTime(2026, 12, 12, 2)), LogicalDate(2026, 12, 11));
      expect(day.dateOf(DateTime(2026, 12, 12, 0, 0)), LogicalDate(2026, 12, 11));
      expect(day.dateOf(DateTime(2026, 12, 11, 23, 59, 59)), LogicalDate(2026, 12, 11));
    });

    test('the day turns exactly at 05:00', () {
      expect(day.dateOf(DateTime(2026, 12, 12, 4, 59, 59, 999)), LogicalDate(2026, 12, 11));
      expect(day.dateOf(DateTime(2026, 12, 12, 5)), LogicalDate(2026, 12, 12));
    });

    test('crosses month and year ends', () {
      expect(day.dateOf(DateTime(2027, 1, 1, 3)), LogicalDate(2026, 12, 31));
      expect(day.dateOf(DateTime(2026, 3, 1, 4, 30)), LogicalDate(2026, 2, 28));
    });

    test('start and end bound the day, end excluded', () {
      final date = LogicalDate(2026, 12, 11);
      expect(day.startOf(date), DateTime(2026, 12, 11, 5));
      expect(day.endOf(date), DateTime(2026, 12, 12, 5));
      expect(day.contains(date, day.startOf(date)), isTrue);
      expect(day.contains(date, DateTime(2026, 12, 12, 4, 59)), isTrue);
      expect(day.contains(date, day.endOf(date)), isFalse);
      expect(day.contains(date, DateTime(2026, 12, 11, 4, 59)), isFalse);
    });

    test('a UTC instant is read in local time', () {
      final local = DateTime(2026, 12, 12, 2);
      expect(day.dateOf(local.toUtc()), LogicalDate(2026, 12, 11));
    });

    test('today follows the clock', () {
      final clock = FixedClock(DateTime(2026, 12, 12, 4, 59));
      expect(day.today(clock), LogicalDate(2026, 12, 11));
      clock.advance(const Duration(minutes: 1));
      expect(day.today(clock), LogicalDate(2026, 12, 12));
    });

    test('fractionOf places an instant along the day', () {
      final date = LogicalDate(2026, 12, 11);
      expect(day.fractionOf(date, DateTime(2026, 12, 11, 5)), 0);
      expect(day.fractionOf(date, DateTime(2026, 12, 11, 17)), 0.5);
      expect(day.fractionOf(date, DateTime(2026, 12, 12, 5)), 1);
      expect(day.fractionOf(date, DateTime(2026, 12, 10)), 0);
      expect(day.fractionOf(date, DateTime(2026, 12, 20)), 1);
    });
  });

  group('LogicalDay with other start hours', () {
    test('a start of 0 is the calendar day', () {
      const midnight = LogicalDay(startHour: 0);
      expect(midnight.dateOf(DateTime(2026, 12, 12, 0, 0)), LogicalDate(2026, 12, 12));
      expect(midnight.dateOf(DateTime(2026, 12, 11, 23, 59)), LogicalDate(2026, 12, 11));
    });

    test('a late start keeps the whole evening and night together', () {
      const late = LogicalDay(startHour: 23);
      expect(late.dateOf(DateTime(2026, 12, 12, 22, 59)), LogicalDate(2026, 12, 11));
      expect(late.dateOf(DateTime(2026, 12, 12, 23)), LogicalDate(2026, 12, 12));
    });

    test('rules compare by start hour', () {
      expect(const LogicalDay(startHour: 4), const LogicalDay(startHour: 4));
      expect(const LogicalDay(startHour: 4), isNot(const LogicalDay()));
    });
  });

  group('ranges', () {
    test('range includes both ends and crosses a month', () {
      final dates = day.range(LogicalDate(2026, 1, 30), LogicalDate(2026, 2, 2)).toList();
      expect(dates.map((d) => d.toString()), <String>[
        '2026-01-30',
        '2026-01-31',
        '2026-02-01',
        '2026-02-02',
      ]);
    });

    test('range of one day, and of none', () {
      final date = LogicalDate(2026, 5, 5);
      expect(day.range(date, date), <LogicalDate>[date]);
      expect(day.range(date, date.previous), isEmpty);
    });

    test('lastDays ends on the given date', () {
      final dates = day.lastDays(LogicalDate(2026, 3, 2), 30).toList();
      expect(dates, hasLength(30));
      expect(dates.first, LogicalDate(2026, 2, 1));
      expect(dates.last, LogicalDate(2026, 3, 2));
      expect(day.lastDays(LogicalDate(2026, 3, 2), 0), isEmpty);
    });
  });

  // New York rules: clocks go forward at 02:00 on the second Sunday of March
  // and back at 02:00 on the first Sunday of November.
  group('daylight-saving changes', skip: canSetTimeZone ? null : 'needs setenv', () {
    final original = Platform.environment['TZ'] ?? 'UTC0';
    setUp(() => setTimeZone('EST5EDT,M3.2.0,M11.1.0'));
    tearDown(() => setTimeZone(original));

    test('the day of the spring change lasts 23 hours and still starts at 05:00', () {
      final before = LogicalDate(2026, 3, 7); // 05:00 Sat to 05:00 Sun, holds the jump.
      expect(day.lengthOf(before), const Duration(hours: 23));
      expect(day.startOf(before).hour, 5);
      expect(day.endOf(before).hour, 5);
      expect(day.lengthOf(LogicalDate(2026, 3, 8)), const Duration(hours: 24));
    });

    test('the day of the autumn change lasts 25 hours', () {
      expect(day.lengthOf(LogicalDate(2026, 10, 31)), const Duration(hours: 25));
      expect(day.lengthOf(LogicalDate(2026, 11, 1)), const Duration(hours: 24));
    });

    test('instants on both sides of the spring jump stay in the previous date', () {
      final beforeJump = DateTime.utc(2026, 3, 8, 6, 59); // 01:59 EST
      final afterJump = DateTime.utc(2026, 3, 8, 7, 0); // 03:00 EDT
      expect(day.dateOf(beforeJump), LogicalDate(2026, 3, 7));
      expect(day.dateOf(afterJump), LogicalDate(2026, 3, 7));
      expect(day.dateOf(DateTime.utc(2026, 3, 8, 8, 59)), LogicalDate(2026, 3, 7)); // 04:59 EDT
      expect(day.dateOf(DateTime.utc(2026, 3, 8, 9, 0)), LogicalDate(2026, 3, 8)); // 05:00 EDT
    });

    test('both passes through the repeated autumn hour stay in the previous date', () {
      final firstPass = DateTime.utc(2026, 11, 1, 5, 30); // 01:30 EDT
      final secondPass = DateTime.utc(2026, 11, 1, 6, 30); // 01:30 EST
      expect(day.dateOf(firstPass), LogicalDate(2026, 10, 31));
      expect(day.dateOf(secondPass), LogicalDate(2026, 10, 31));
      expect(day.dateOf(DateTime.utc(2026, 11, 1, 9, 59)), LogicalDate(2026, 10, 31)); // 04:59 EST
      expect(day.dateOf(DateTime.utc(2026, 11, 1, 10, 0)), LogicalDate(2026, 11, 1)); // 05:00 EST
    });

    test('every hour of a year belongs to exactly the day that contains it', () {
      for (final startHour in <int>[0, 1, 2, 3, 5, 23]) {
        final rule = LogicalDay(startHour: startHour);
        var instant = DateTime.utc(2026, 1, 1, 0, 30);
        final end = DateTime.utc(2027, 1, 1);
        LogicalDate? previous;
        while (instant.isBefore(end)) {
          final date = rule.dateOf(instant);
          expect(rule.contains(date, instant), isTrue, reason: '$instant start $startHour');
          if (previous != null) {
            expect(date.differenceInDays(previous), anyOf(0, 1), reason: '$instant');
          }
          previous = date;
          instant = instant.add(const Duration(hours: 1));
        }
      }
    });

    test('days tile the year with no gap and no overlap', () {
      for (final startHour in <int>[1, 2, 5]) {
        final rule = LogicalDay(startHour: startHour);
        for (final date in rule.range(LogicalDate(2026, 1, 1), LogicalDate(2026, 12, 31))) {
          expect(rule.endOf(date), rule.startOf(date.next));
          expect(rule.lengthOf(date).inHours, anyOf(23, 24, 25));
        }
      }
    });

    test('a start hour that does not exist that night begins after the gap', () {
      const rule = LogicalDay(startHour: 2);
      final date = LogicalDate(2026, 3, 8);
      expect(rule.startOf(date).toUtc(), DateTime.utc(2026, 3, 8, 7)); // 03:00 EDT
      expect(rule.dateOf(DateTime.utc(2026, 3, 8, 6, 59)), LogicalDate(2026, 3, 7));
      expect(rule.dateOf(DateTime.utc(2026, 3, 8, 7)), date);
    });
  });
}
