import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/agenda/series_dates.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

import 'agenda_fixtures.dart';

const int mon = DateTime.monday, wed = DateTime.wednesday, tue = DateTime.tuesday;

List<LogicalDate> take(SeriesDates dates, [int days = 400]) =>
    dates.between(dates.first, dates.first.addDays(days)).toList();

void main() {
  test('one date without a rule', () {
    final dates = SeriesDates(first: d(3, 4));
    expect(take(dates), [d(3, 4)]);
    expect(dates.between(d(3, 5), d(3, 9)), isEmpty);
    expect(dates.last, d(3, 4));
    expect(dates.countBefore(d(3, 4)), 0);
    expect(dates.countBefore(d(3, 5)), 1);
  });

  test('last date of counted, dated, doubly ended and endless rules', () {
    SeriesDates daily({int? count, LogicalDate? until}) => SeriesDates(
      first: d(1, 1),
      recurrence: Recurrence(unit: RecurrenceUnit.day, interval: 3, count: count, until: until),
    );
    expect(daily(count: 4).last, d(1, 10));
    expect(daily(until: d(6, 1)).last, d(5, 31));
    expect(daily(count: 2, until: LogicalDate(2040, 1, 1)).last, d(1, 4));
    expect(daily(until: LogicalDate(2025, 1, 1)).last, isNull);
    expect(daily().last, isNull);
    expect(daily().isEndless, isTrue);
  });

  test('alignment moves the start on to the first real date', () {
    final dates = SeriesDates(first: d(1, 5), recurrence: weekly({wed}, count: 2)).aligned()!;
    expect(take(dates), [d(1, 7), d(1, 14)]);
    final never = SeriesDates(
      first: d(1, 5),
      recurrence: weekly({wed}, until: d(1, 6)),
    );
    expect(never.aligned(), isNull);
  });

  group('splitting', () {
    test('a counted series shares its count out', () {
      final dates = SeriesDates(first: d(1, 5), recurrence: weekly({mon, wed}, count: 5));
      expect(take(dates.endingBefore(d(1, 12))), [d(1, 5), d(1, 7)]);
      expect(take(dates.startingAt(d(1, 12))), [d(1, 12), d(1, 14), d(1, 19)]);
      expect(dates.startingAt(d(1, 12)).recurrence!.count, 3);
    });

    test('a month-end series split in February stays on the 31st', () {
      final dates = SeriesDates(
        first: d(1, 31),
        recurrence: const Recurrence(unit: RecurrenceUnit.month, count: 5),
      );
      final late = dates.startingAt(d(2, 28));
      expect(late.recurrence!.count, 4);
      expect(take(late), [d(2, 28), d(3, 31), d(4, 30), d(5, 31)]);
      expect(late.countBefore(d(4, 1)), 2);
      expect(take(late.startingAt(d(4, 30))), [d(4, 30), d(5, 31)]);
    });
  });

  group('moving', () {
    test('daily shifts everything, the end too', () {
      final dates = SeriesDates(
        first: d(1, 1),
        recurrence: Recurrence(unit: RecurrenceUnit.day, interval: 2, until: d(1, 6)),
      );
      expect(take(dates.moved(d(1, 3), d(1, 4)).dates), [d(1, 2), d(1, 4), d(1, 6)]);
    });

    test('weekly moves one weekday and leaves the others', () {
      final dates = SeriesDates(first: d(1, 5), recurrence: weekly({mon, wed}, count: 4));
      final move = dates.moved(d(1, 12), d(1, 13));
      expect(take(move.dates), [d(1, 6), d(1, 7), d(1, 13), d(1, 14)]);
      expect(move.map(d(1, 7)), d(1, 7));
      expect(move.map(d(1, 5)), d(1, 6));
    });

    test('moving a weekday past another loses none at either end', () {
      final dates = SeriesDates(first: d(1, 5), recurrence: weekly({mon, wed}, count: 5));
      final moved = dates.moved(d(1, 19), d(1, 23)).dates;
      expect(take(moved), [d(1, 7), d(1, 9), d(1, 14), d(1, 16), d(1, 21), d(1, 23)]);
    });

    test('every second week, dragged past the end, is not lost', () {
      // Thursday 26 February, Monday 9 March; the Thursday goes two weeks on.
      final dates = SeriesDates(
        first: d(2, 26),
        recurrence: weekly({DateTime.monday, DateTime.thursday}, interval: 2, until: d(3, 11)),
      );
      final moved = dates.moved(d(2, 26), d(3, 11)).dates;
      expect(moved.between(d(1, 1), d(12, 31)), [d(3, 9), d(3, 11)]);
    });

    test('every second week follows into the next week', () {
      final dates = SeriesDates(first: d(1, 5), recurrence: weekly({}, interval: 2));
      expect(take(dates.moved(d(1, 19), d(1, 27)).dates, 30), [d(1, 13), d(1, 27), d(2, 10)]);
      final two = SeriesDates(first: d(1, 5), recurrence: weekly({mon, wed}, interval: 2));
      expect(take(two.moved(d(1, 5), d(1, 13)).dates, 15), [
        d(1, 13),
        d(1, 14),
        d(1, 27),
        d(1, 28),
      ]);
    });

    test('monthly takes the new day of the month', () {
      final dates = SeriesDates(
        first: d(1, 31),
        recurrence: const Recurrence(unit: RecurrenceUnit.month),
      );
      expect(take(dates.moved(d(2, 28), d(2, 27)).dates, 70), [d(1, 27), d(2, 27), d(3, 27)]);
      expect(take(dates.moved(d(2, 28), d(3, 2)).dates, 60), [d(2, 2), d(3, 2), d(4, 2)]);
    });

    test('monthly from February to the 31st finds an anchor that holds it', () {
      final dates = SeriesDates(
        first: d(2, 10),
        recurrence: const Recurrence(unit: RecurrenceUnit.month, count: 3),
      );
      final moved = dates.moved(d(3, 10), d(3, 31)).dates;
      expect(take(moved), [d(2, 28), d(3, 31), d(4, 30)]);
    });

    test('yearly on 29 February', () {
      final dates = SeriesDates(
        first: LogicalDate(2027, 2, 10),
        recurrence: const Recurrence(unit: RecurrenceUnit.year),
      );
      final moved = dates.moved(LogicalDate(2028, 2, 10), LogicalDate(2028, 2, 29)).dates;
      expect(take(moved, 800), [
        LogicalDate(2027, 2, 28),
        LogicalDate(2028, 2, 29),
        LogicalDate(2029, 2, 28),
      ]);
    });
  });

  test('the date that was moved is always a date afterwards', () {
    final rules = <Recurrence>[
      const Recurrence(unit: RecurrenceUnit.day, interval: 3, count: 9),
      Recurrence(unit: RecurrenceUnit.day, until: d(3, 1)),
      weekly({}, interval: 2, count: 6),
      weekly({mon, wed, DateTime.saturday}, count: 11),
      weekly({mon, tue, DateTime.sunday}, interval: 3, until: d(5, 1)),
      const Recurrence(unit: RecurrenceUnit.month, count: 7),
      const Recurrence(unit: RecurrenceUnit.month, interval: 5),
      const Recurrence(unit: RecurrenceUnit.year, count: 3),
    ];
    for (final rule in rules) {
      final dates = SeriesDates(first: d(1, 5), recurrence: rule).aligned()!;
      for (final from in dates.between(d(1, 1), LogicalDate(2027, 6, 1)).take(12)) {
        for (var days = -20; days <= 40; days++) {
          final to = from.addDays(days);
          final moved = dates.moved(from, to);
          expect(moved.dates.includes(to), isTrue, reason: '$rule: $from to $to');
          expect(moved.map(from), to);
          expect(moved.dates.includes(moved.dates.first), isTrue, reason: '$rule $from $to');
        }
      }
    }
  });
}
