import 'dart:math';

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/agenda/agenda.dart';
import 'package:disciline/domain/agenda/appointment.dart';
import 'package:disciline/domain/agenda/appointment_details.dart';
import 'package:disciline/domain/agenda/occurrence.dart';
import 'package:disciline/domain/agenda/series_dates.dart';
import 'package:disciline/domain/agenda/series_editor.dart';
import 'package:disciline/domain/models/stored_record.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/domain_fixtures.dart' show SequentialIds;
import 'agenda_fixtures.dart';

/// Random series, exceptions and edits, checked against what the contract
/// promises, worked out here the slow way from the occurrences themselves.
void main() {
  for (final (name, moves) in [('values', false), ('moves', true)]) {
    test('random edits of $name do what they promise and no more', () {
      for (var seed = 0; seed < 4000; seed++) {
        _Case(Random(seed), seed).run(moves: moves);
      }
    });
  }

  test('a changed rule keeps the edited occurrence and the earlier ones', () {
    for (var seed = 0; seed < 3000; seed++) {
      _Case(Random(seed), seed).runRule();
    }
  });

  test('random series split and move without losing a date', () {
    for (var seed = 0; seed < 4000; seed++) {
      _Case(Random(seed), seed).runDates();
    }
  });
}

class _Case {
  _Case(this.random, this.seed);

  final Random random;
  final int seed;
  final Map<String, AppointmentSeries> series = {};
  final Map<String, AppointmentException> exceptions = {};
  final SequentialIds ids = SequentialIds();

  int pick(int max) => random.nextInt(max);

  Recurrence _rule() {
    final unit = RecurrenceUnit.values[pick(4)];
    return Recurrence(
      unit: unit,
      interval: 1 + pick(3),
      weekdays: unit == RecurrenceUnit.week ? {for (var i = pick(4); i > 0; i--) 1 + pick(7)} : {},
      count: 2 + pick(8),
    );
  }

  SeriesDates _dates() {
    final counted = SeriesDates(
      first: LogicalDate(2026, 1, 20 + pick(50)),
      recurrence: _rule(),
    ).aligned()!;
    if (pick(2) == 0) return counted;
    return SeriesDates(
      first: counted.first,
      anchor: counted.anchor,
      recurrence: counted.recurrence!.copyWith(count: null, until: counted.last!.addDays(pick(3))),
    );
  }

  static List<LogicalDate> _list(SeriesDates dates) =>
      dates.between(LogicalDate(2000, 1, 1), LogicalDate(2100, 1, 1)).toList();

  void runDates() {
    final dates = _dates();
    final all = _list(dates);
    expect(dates.last, all.last, reason: 'seed $seed, $dates');
    final date = all[pick(all.length)];
    final index = all.indexOf(date);
    expect(dates.countBefore(date), index, reason: 'seed $seed, $dates');
    if (index > 0) {
      expect(
        [..._list(dates.endingBefore(date)), ..._list(dates.startingAt(date))],
        all,
        reason: 'seed $seed, $dates split at $date',
      );
    }
    final to = date.addDays(pick(61) - 30);
    final move = dates.moved(date, to);
    final reason = 'seed $seed, $dates moved from $date to $to gave ${move.dates}';
    expect(move.map(date), to, reason: reason);
    expect(_list(move.dates), containsAll(all.map(move.map).toSet()), reason: reason);
    if (dates.recurrence!.unit != RecurrenceUnit.week) {
      expect(_list(move.dates), hasLength(all.length), reason: reason);
    }
  }

  void runRule() {
    final dates = _dates();
    _store(
      AgendaPlan(
        series: [seriesAt(at(dates.first, pick(24))).withDates(dates, updatedAt: created)],
      ),
    );
    for (var i = pick(4); i > 0; i--) {
      final now = _all();
      final target = now[pick(now.length)];
      final editor = _editor(target.series.id);
      if (pick(2) == 0 && now.length > 1) {
        _store(editor.delete(target.date, scope: EditScope.thisOne));
      } else {
        _store(
          editor.edit(
            target.date,
            _changed(target.details, move: false),
            scope: EditScope.thisOne,
          )!,
        );
      }
    }
    final before = _all();
    final target = before[pick(before.length)];
    final wanted = _changed(target.details, move: false);
    final open = _rule().copyWith(count: null, until: target.date.addDays(100));
    final rule = open.unit == RecurrenceUnit.week
        ? open.copyWith(weekdays: {...open.weekdays, target.date.weekday})
        : open;
    final reason = 'seed $seed, $rule from ${target.date} in ${target.series.dates}';
    final plan = _editor(target.series.id)
        .edit(target.date, wanted, scope: EditScope.thisAndFollowing, recurrence: rule);
    expect(plan, isNotNull, reason: reason);
    _store(plan!);
    final after = _all();
    final earlier = before.where((o) => o.date.isBefore(target.date)).map((o) => o.details);
    expect(
      _lines(after.where((o) => o.date.isBefore(target.date)).map((o) => o.details)),
      _lines(earlier),
      reason: reason,
    );
    expect(
      after.singleWhere((o) => o.date == target.date, orElse: () => fail(reason)).details,
      wanted,
      reason: reason,
    );
  }

  void _store(AgendaPlan plan) {
    for (final s in plan.series) {
      series[s.id] = s;
    }
    for (final e in plan.exceptions) {
      exceptions[e.id] = e;
    }
  }

  List<AppointmentOccurrence> _all() =>
      Agenda(AgendaSnapshot(series: [...series.values], exceptions: [...exceptions.values]))
          .onDays(LogicalDate(2020, 1, 1), LogicalDate(2080, 1, 1));

  SeriesEditor _editor(String id) => SeriesEditor(
    series: series[id]!,
    exceptions: exceptions.values,
    now: edited,
    newId: ids.newId,
  );

  static String _line(AppointmentDetails x) => '${x.time} ${x.title} ${x.place} ${x.reminders}';

  static List<String> _lines(Iterable<AppointmentDetails> all) => all.map(_line).toList()..sort();

  void run({required bool moves}) {
    final start = LogicalDate(2026, 1, 20 + pick(50));
    final fresh = seriesAt(at(start, pick(24), pick(1500)), recurrence: _rule());
    final aligned = fresh.dates.aligned()!;
    _store(AgendaPlan(series: [fresh.withDates(aligned, updatedAt: created)]));

    // Single edits first, then wider ones on what is there.
    for (var step = 0; step < 6; step++) {
      final now = _all();
      if (now.isEmpty) return;
      final target = now[pick(now.length)];
      final editor = _editor(target.series.id);
      if (step < 4) {
        _store(
          pick(3) == 0
              ? editor.delete(target.date, scope: EditScope.thisOne)
              : editor.edit(
                  target.date,
                  _changed(target.details, move: pick(3) == 0),
                  scope: EditScope.thisOne,
                )!,
        );
        continue;
      }
      _check(now, target, editor, moves: moves);
    }
  }

  AppointmentDetails _changed(AppointmentDetails details, {required bool move}) => details.copyWith(
    title: pick(2) == 0 ? 'T${pick(9)}' : null,
    place: pick(3) == 0 ? 'P${pick(9)}' : null,
    reminders: pick(3) == 0 ? [pick(60)] : null,
    time: move ? at(details.time.firstDate.addDays(pick(41) - 20), pick(24), pick(1500)) : null,
  );

  void _check(
    List<AppointmentOccurrence> before,
    AppointmentOccurrence target,
    SeriesEditor editor, {
    required bool moves,
  }) {
    final scope = pick(2) == 0 ? EditScope.all : EditScope.thisAndFollowing;
    final wanted = _changed(target.details, move: moves);
    final change = AppointmentChange.between(target.details, wanted);
    final reason =
        'seed $seed, $scope of ${target.date} in ${target.series.dates}: '
        '${_line(target.details)} -> ${_line(wanted)}';
    bool reached(AppointmentOccurrence o) =>
        o.series.id == target.series.id &&
        (scope == EditScope.all || !o.date.isBefore(target.date) || !target.repeats);

    final plan = editor.edit(target.date, wanted, scope: scope);
    expect(plan, isNotNull, reason: 'refused; $reason');
    _store(plan!);
    final after = _all();
    final lines = _lines(after.map((o) => o.details));
    expect(lines, contains(_line(wanted)), reason: 'edited one lost; $reason');
    for (final o in before.where((o) => !reached(o))) {
      expect(lines, contains(_line(o.details)), reason: 'an untouched one changed; $reason');
    }
    for (final s in series.values.where((s) => !s.isDeleted)) {
      expect(after.any((o) => o.series.id == s.id), isTrue, reason: 'empty series; $reason');
    }

    final shift = change.time == null ? 0 : change.time!.firstDate.differenceInDays(target.date);
    final unit = target.series.recurrence?.unit;
    if (shift != 0 && (unit == RecurrenceUnit.month || unit == RecurrenceUnit.year)) {
      expect(after.length, before.length, reason: reason);
    }
    if (shift != 0 && unit != null && unit != RecurrenceUnit.day) return;
    final expected = _lines([
      for (final o in before)
        if (!reached(o))
          o.details
        else
          change.applyTo(o.details).copyWith(time: change.time?.startingOn(o.date.addDays(shift))),
    ]);
    expect(lines, expected, reason: reason);
  }
}
