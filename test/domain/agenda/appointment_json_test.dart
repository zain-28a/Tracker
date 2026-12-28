import 'dart:convert';

import 'package:disciline/domain/agenda/appointment.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/appointment_time.dart';
import 'package:disciline/domain/agenda/wall_date_time.dart';
import 'package:disciline/domain/models/json.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

import 'agenda_fixtures.dart';

Object? roundTrip(Object? json) => jsonDecode(jsonEncode(json));

void main() {
  test('series survive JSON', () {
    final timed = AppointmentSeries(
      id: 'a',
      details: AppointmentDetails(
        title: 'محاضرة',
        time: at(d(1, 31), 23, 120),
        color: 1,
        place: 'القاعة 3',
        note: 'n',
        reminders: const [30, 5, 30],
      ),
      recurrence: Recurrence(unit: RecurrenceUnit.month, until: d(9, 1)),
      anchor: d(1, 1),
      createdAt: created,
      updatedAt: edited,
      deletedAt: edited,
    );
    expect(timed.details.reminders, [5, 30]);
    expect(AppointmentSeries.fromJson(roundTrip(timed.toJson())), timed);
    final allDay = seriesAt(AllDaySpan(d(1, 1), d(1, 3)));
    expect(AppointmentSeries.fromJson(roundTrip(allDay.toJson())), allDay);
  });

  test('exceptions survive JSON; cancelled and changed stay apart', () {
    final cancelled = exceptionOn(d(1, 1));
    final changed = exceptionOn(
      d(1, 1),
      change: AppointmentChange(time: at(d(1, 2), 9), note: '', reminders: const []),
    );
    for (final exception in [cancelled, changed]) {
      final read = AppointmentException.fromJson(roundTrip(exception.toJson()));
      expect(read, exception);
      expect(read.isCancelled, exception.isCancelled);
    }
    expect(changed.toJson()['change'], isNot(contains('title')));
  });

  test('bad data names its place', () {
    final json = seriesAt(at(d(1, 1), 9)).toJson();
    json['time'] = {'type': 'timed', 'start': '2026-01-01T25:00', 'end': '2026-01-01T10:00'};
    expect(
      () => AppointmentSeries.fromJson(json, 'series[2]'),
      throwsA(isA<ModelFormatException>().having((e) => e.path, 'path', 'series[2].time.start')),
    );
  });

  test('validation', () {
    expect(detailsAt(at(d(1, 1), 9)).validate(), isEmpty);
    final bad = detailsAt(
      TimedSpan(WallDateTime.at(d(1, 1), 9), WallDateTime.at(d(1, 1), 8)),
      title: ' ',
      reminders: const [-5],
    );
    expect(bad.validate(), {
      AppointmentIssue.missingTitle,
      AppointmentIssue.endsBeforeStart,
      AppointmentIssue.invalidReminder,
    });
  });

  test('wall-clock times', () {
    final time = WallDateTime.at(d(1, 1), 23, 45);
    expect(WallDateTime.parse(time.toString()), time);
    expect(WallDateTime.of(time.toInstant()), time);
    expect(TimedSpan.lasting(time, 30).end, WallDateTime.at(d(1, 2), 0, 15));
    expect(() => WallDateTime.parse('2026-02-30T10:00'), throwsFormatException);
    expect(() => WallDateTime.parse('soon'), throwsFormatException);
  });
}
