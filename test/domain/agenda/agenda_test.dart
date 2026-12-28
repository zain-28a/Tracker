import 'dart:io';

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/agenda/agenda.dart';
import 'package:disciline/domain/agenda/appointment.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/time_zone.dart';
import 'agenda_fixtures.dart';

const Recurrence daily = Recurrence(unit: RecurrenceUnit.day);

Agenda agendaOf(
  List<AppointmentSeries> series, [
  List<AppointmentException> exceptions = const <AppointmentException>[],
]) => Agenda(AgendaSnapshot(series: series, exceptions: exceptions));

void main() {
  group('ranges', () {
    test('expands a series over the days asked for', () {
      final agenda = agendaOf([seriesAt(at(d(1, 1), 9), recurrence: daily)]);
      final found = agenda.onDays(d(5, 1), d(5, 3));
      expect(found.map((o) => o.date), [d(5, 1), d(5, 2), d(5, 3)]);
      expect(found.first.start, DateTime(2026, 5, 1, 9));
      expect(found.first.end, DateTime(2026, 5, 1, 10));
      expect(agenda.onDays(LogicalDate(2025, 1, 1), LogicalDate(2025, 12, 31)), isEmpty);
    });

    test('an hour after midnight belongs to the day before', () {
      final agenda = agendaOf([seriesAt(at(d(1, 13), 2))]);
      expect(agenda.onDay(d(1, 13)), isEmpty);
      final found = agenda.onDay(d(1, 12)).single;
      expect(found.date, d(1, 13));
      expect(found.firstDay(agenda.logicalDay), d(1, 12));
    });

    test('finds a long appointment in its middle and not after its end', () {
      final trip = TimedSpan(WallDateTime.at(d(1, 10), 22), WallDateTime.at(d(1, 14), 5));
      final agenda = agendaOf([seriesAt(trip)]);
      expect(agenda.onDay(d(1, 12)), hasLength(1));
      expect(agenda.onDay(d(1, 13)).single.lastDay(agenda.logicalDay), d(1, 13));
      expect(agenda.onDay(d(1, 14)), isEmpty, reason: 'the end is exclusive');
    });

    test('whole days cover logical days', () {
      final agenda = agendaOf([seriesAt(AllDaySpan(d(1, 10), d(1, 11)))]);
      final found = agenda.onDay(d(1, 11)).single;
      expect(found.start, DateTime(2026, 1, 10, 5));
      expect(found.end, DateTime(2026, 1, 12, 5));
      expect(agenda.onDay(d(1, 9)), isEmpty);
      expect(agenda.onDay(d(1, 12)), isEmpty);
    });

    test('an appointment that takes no time is found where it starts', () {
      final agenda = agendaOf([seriesAt(at(d(1, 10), 9, 0))]);
      final nine = DateTime(2026, 1, 10, 9);
      expect(agenda.between(nine, nine.add(const Duration(hours: 1))), hasLength(1));
      expect(agenda.between(nine.subtract(const Duration(hours: 1)), nine), isEmpty);
    });

    test('order: start, whole days first, longer first', () {
      final agenda = agendaOf([
        seriesAt(at(d(1, 10), 5), id: 'short'),
        seriesAt(at(d(1, 10), 5, 120), id: 'long'),
        seriesAt(AllDaySpan.on(d(1, 10)), id: 'day'),
      ]);
      expect(agenda.onDay(d(1, 10)).map((o) => o.series.id), ['day', 'long', 'short']);
    });

    test('deleted series are left out', () {
      final gone = seriesAt(at(d(1, 1), 9)).copyWith(deletedAt: edited);
      expect(agendaOf([gone]).onDay(d(1, 1)), isEmpty);
    });
  });

  group('exceptions', () {
    final series = seriesAt(at(d(1, 1), 9), recurrence: daily);

    test('cancelled, renamed and moved', () {
      final agenda = agendaOf(
        [series],
        [
          exceptionOn(d(1, 2)),
          exceptionOn(
            d(1, 3),
            id: 'y',
            change: AppointmentChange(title: 'Exam'),
          ),
          exceptionOn(
            d(1, 4),
            id: 'z',
            change: AppointmentChange(time: at(d(3, 1), 15)),
          ),
        ],
      );
      final january = agenda.onDays(d(1, 1), d(1, 5));
      expect(january.map((o) => o.date), [d(1, 1), d(1, 3), d(1, 5)]);
      expect(january[1].details.title, 'Exam');
      final march = agenda.onDay(d(3, 1));
      expect(march.map((o) => o.date), [d(3, 1), d(1, 4)]);
      expect(march.last.start, DateTime(2026, 3, 1, 15));
      expect(agenda.occurrence('s', d(1, 4)), march.last);
      expect(agenda.occurrence('s', d(1, 2)), isNull);
      expect(agenda.occurrence('nope', d(1, 1)), isNull);
    });

    test('an exception on a date the rule no longer has is ignored', () {
      final agenda = agendaOf(
        [seriesAt(at(d(1, 1), 9))],
        [exceptionOn(d(1, 2), change: AppointmentChange(time: at(d(1, 8), 9)))],
      );
      expect(agenda.onDay(d(1, 8)), isEmpty);
    });

    test('of two for one date, the newer counts', () {
      final agenda = agendaOf(
        [series],
        [
          exceptionOn(
            d(1, 2),
            change: AppointmentChange(title: 'New'),
            updatedAt: edited,
          ),
          exceptionOn(d(1, 2), id: 'y'),
        ],
      );
      expect(agenda.onDay(d(1, 2)).single.details.title, 'New');
    });
  });

  group('reminders', () {
    test('fall in the window, from occurrences beyond it', () {
      final agenda = agendaOf([
        seriesAt(at(d(1, 1), 9), recurrence: daily, reminders: [10, 0, 2 * 1440]),
      ]);
      final due = agenda.remindersBetween(DateTime(2026, 2, 1), DateTime(2026, 2, 2));
      expect(due.map((r) => r.key), ['s@2026-02-01#10', 's@2026-02-01#0', 's@2026-02-03#2880']);
      expect(due.first.at, DateTime(2026, 2, 1, 8, 50));
    });

    test('the window includes its start and not its end', () {
      final agenda = agendaOf([
        seriesAt(at(d(1, 1), 9), reminders: [0]),
      ]);
      final nine = DateTime(2026, 1, 1, 9);
      expect(agenda.remindersBetween(nine, nine.add(const Duration(minutes: 1))), hasLength(1));
      expect(agenda.remindersBetween(nine.subtract(const Duration(hours: 1)), nine), isEmpty);
    });

    test('whole days count back from nine in the morning', () {
      final agenda = agendaOf([
        seriesAt(AllDaySpan.on(d(1, 10)), reminders: [0, 1440]),
      ]);
      final due = agenda.remindersBetween(DateTime(2026, 1, 1), DateTime(2026, 2, 1));
      expect(due.map((r) => r.at), [DateTime(2026, 1, 9, 9), DateTime(2026, 1, 10, 9)]);
      final morning = agenda.remindersBetween(
        DateTime(2026, 1, 10, 9),
        DateTime(2026, 1, 10, 9, 1),
      );
      expect(morning, hasLength(1));
    });

    test('an exception has its own reminders, and a cancelled one has none', () {
      final agenda = agendaOf(
        [
          seriesAt(at(d(1, 1), 9), recurrence: daily, reminders: [0]),
        ],
        [
          exceptionOn(d(1, 2)),
          exceptionOn(
            d(1, 9),
            id: 'y',
            change: AppointmentChange(reminders: [7 * 1440]),
          ),
        ],
      );
      final due = agenda.remindersBetween(DateTime(2026, 1, 2), DateTime(2026, 1, 3));
      expect(due.single.key, 's@2026-01-09#10080');
    });
  });

  group('clock changes', () {
    // New York rules: forward on 8 March 2026, back on 1 November 2026.
    setUp(() => setTimeZone('EST5EDT,M3.2.0,M11.1.0'));
    tearDown(() => setTimeZone(Platform.environment['TZ'] ?? 'UTC0'));

    test('nine o\'clock stays nine o\'clock', () {
      final agenda = agendaOf([
        seriesAt(at(d(3, 1), 9), recurrence: daily, reminders: [1440]),
      ]);
      for (final o in agenda.onDays(d(3, 6), d(3, 10))) {
        expect((o.start.hour, o.end.hour), (9, 10));
      }
      expect(DateTime(2026, 3, 7, 9).timeZoneOffset, isNot(DateTime(2026, 3, 8, 9).timeZoneOffset));
      final due = agenda.remindersBetween(DateTime(2026, 3, 7), DateTime(2026, 3, 8));
      expect(due.single.at, DateTime(2026, 3, 7, 9), reason: 'the day before at the same time');
    });

    test('a night through the change keeps its wall-clock ends', () {
      final night = TimedSpan(WallDateTime.at(d(3, 7), 22), WallDateTime.at(d(3, 8), 6));
      final o = agendaOf([seriesAt(night)]).onDay(d(3, 7)).single;
      expect((o.start.hour, o.end.hour), (22, 6));
      expect(o.end.difference(o.start), const Duration(hours: 7));
    });

    test('a time inside the gap moves on and keeps its length', () {
      final gap = TimedSpan(WallDateTime.at(d(3, 8), 2, 30), WallDateTime.at(d(3, 8), 3, 15));
      final o = agendaOf([seriesAt(gap)]).onDay(d(3, 7)).single;
      expect(o.start, DateTime(2026, 3, 8, 3, 30));
      expect(o.end.difference(o.start), const Duration(minutes: 45));
    });
  }, skip: !canSetTimeZone);
}
