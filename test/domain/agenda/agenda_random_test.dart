import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/agenda/agenda.dart';
import 'package:disciline/domain/agenda/appointment.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/time_zone.dart';
import 'agenda_fixtures.dart';

/// Ranges and reminders of random agendas beside both clock changes, checked
/// against a walk through every occurrence there is.
void main() {
  // The first changes at two in the morning, the second at midnight.
  for (final zone in ['EST5EDT,M3.2.0,M11.1.0', 'EET-2EEST,M3.2.0/0,M11.1.0/0']) {
    group(zone, () {
      setUp(() => setTimeZone(zone));
      tearDown(() => setTimeZone(Platform.environment['TZ'] ?? 'UTC0'));

      test('ranges and reminders miss nothing and add nothing', () {
        for (var seed = 0; seed < 1500; seed++) {
          _check(Random(seed), 'seed $seed');
        }
      });
    }, skip: !canSetTimeZone);
  }
}

AppointmentTime _time(Random random, LogicalDate date) => random.nextInt(3) == 0
    ? AllDaySpan(date, date.addDays(random.nextInt(4)))
    : at(date, random.nextInt(24), 15 * random.nextInt(random.nextBool() ? 8 : 300));

void _check(Random random, String reason) {
  final change = random.nextBool() ? LogicalDate(2026, 3, 8) : LogicalDate(2026, 11, 1);
  List<int> reminders() => [
    for (var i = random.nextInt(3); i > 0; i--)
      const [0, 30, 90, 1440, 1500, 10080][random.nextInt(6)],
  ];
  final series = [
    for (var i = 0; i < 3; i++)
      seriesAt(
        _time(random, change.addDays(-random.nextInt(20))),
        id: 's$i',
        reminders: reminders(),
        recurrence: random.nextInt(4) == 0
            ? null
            : Recurrence(
                unit: RecurrenceUnit.values[random.nextInt(2)],
                interval: 1 + random.nextInt(3),
                count: 30,
              ),
      ),
  ];
  final exceptions = [
    for (final s in series)
      for (final date in s.dates.between(s.dates.first, change.addDays(9)))
        if (random.nextInt(5) == 0)
          AppointmentException(
            id: '${s.id}$date',
            seriesId: s.id,
            date: date,
            createdAt: created,
            updatedAt: created,
            change: random.nextInt(3) == 0
                ? null
                : AppointmentChange(
                    time: random.nextBool()
                        ? _time(random, date.addDays(random.nextInt(31) - 15))
                        : null,
                    reminders: random.nextBool() ? reminders() : null,
                  ),
          ),
  ];
  for (final s in series) {
    expect(AppointmentSeries.fromJson(jsonDecode(jsonEncode(s.toJson()))), s, reason: reason);
  }
  for (final e in exceptions) {
    expect(AppointmentException.fromJson(jsonDecode(jsonEncode(e.toJson()))), e, reason: reason);
  }

  final logicalDay = LogicalDay(startHour: const [0, 2, 5][random.nextInt(3)]);
  final agenda = Agenda(
    AgendaSnapshot(series: series, exceptions: exceptions),
    logicalDay: logicalDay,
  );
  final all = [
    for (final s in series)
      for (final date in s.dates.between(s.dates.first, s.dates.last!))
        ?agenda.occurrence(s.id, date),
  ];
  final from = DateTime(
    change.year,
    change.month,
    change.day - 2 + random.nextInt(4),
    random.nextInt(24),
  );
  final to = from.add(Duration(minutes: 1 + random.nextInt(4000)));

  Set<String> keys(Iterable<dynamic> items) => {for (final item in items) item.key as String};
  final found = agenda.between(from, to);
  expect(found, hasLength(keys(found).length), reason: reason);
  expect(
    keys(found),
    keys(
      all.where(
        (o) =>
            o.start.isBefore(to) &&
            (o.end.isAfter(from) || (o.start == o.end && !o.start.isBefore(from))),
      ),
    ),
    reason: reason,
  );
  for (final o in all) {
    expect(o.end.isBefore(o.start), isFalse, reason: '$reason, $o');
    // Every day an occurrence says it touches lists it, and no other does.
    if (random.nextInt(10) == 0) {
      final first = o.firstDay(logicalDay), last = o.lastDay(logicalDay);
      for (final date in logicalDay.range(first.previous, last.next)) {
        expect(
          keys(agenda.onDay(date)).contains(o.key),
          !date.isBefore(first) && !date.isAfter(last),
          reason: '$reason, $o on $date',
        );
      }
    }
  }

  final due = agenda.remindersBetween(from, to);
  // A window that holds everything has every reminder of every occurrence.
  final wide = agenda.remindersBetween(DateTime(2025), DateTime(2030));
  expect(
    keys(due),
    keys(wide.where((r) => !r.at.isBefore(from) && r.at.isBefore(to))),
    reason: reason,
  );
  expect(keys(wide), {
    for (final o in all)
      for (final minutes in o.details.reminders) '${o.key}#$minutes',
  }, reason: reason);
}
