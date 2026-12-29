import '../../core/time/logical_day.dart';
import '../models/json.dart';
import '../recurrence/recurrence.dart';
import 'agenda.dart';
import 'appointment.dart';
import 'appointment_details.dart';
import 'series_dates.dart';

/// How far an edit or a delete of a repeating appointment goes.
enum EditScope {
  /// Only this occurrence.
  thisOne,

  /// This occurrence and every later one.
  thisAndFollowing,

  /// The whole series.
  all,
}

/// The records an edit writes, to be stored together or not at all.
class AgendaPlan {
  /// Creates a plan.
  const AgendaPlan({
    this.series = const <AppointmentSeries>[],
    this.exceptions = const <AppointmentException>[],
  });

  /// The series to store; deleted ones carry their `deletedAt` stamp.
  final List<AppointmentSeries> series;

  /// The exceptions to store, likewise.
  final List<AppointmentException> exceptions;

  /// Whether there is nothing to store.
  bool get isEmpty => series.isEmpty && exceptions.isEmpty;
}

/// Decides what an edit or a delete of one occurrence means for its series.
/// Pure: it returns an [AgendaPlan] and stores nothing.
///
/// Two rules hold for every edit:
///
/// - The occurrence that was edited ends up exactly as the user left it.
/// - Only the values the user changed spread to the others. A value changed
///   for several occurrences also replaces what single ones had set for
///   themselves; values that were not touched keep their exceptions.
class SeriesEditor {
  /// Creates an editor for [series] and its live [exceptions]. [now] stamps
  /// the records and [newId] names new ones.
  SeriesEditor({
    required this.series,
    required Iterable<AppointmentException> exceptions,
    required this.now,
    required this.newId,
  }) : _exceptions =
           Agenda.exceptionsBySeries(exceptions)[series.id] ??
           const <LogicalDate, AppointmentException>{};

  /// The series being edited.
  final AppointmentSeries series;

  /// The instant of the edit.
  final DateTime now;

  /// Makes the ids of new records.
  final String Function() newId;

  final Map<LogicalDate, AppointmentException> _exceptions;

  /// The scopes that make sense for [series]: none to choose from when it
  /// does not repeat, and not "this one" when the rule itself was changed.
  static List<EditScope> scopesFor(AppointmentSeries series, {bool recurrenceChanged = false}) {
    if (!series.repeats) return const <EditScope>[EditScope.all];
    return <EditScope>[
      if (!recurrenceChanged) EditScope.thisOne,
      EditScope.thisAndFollowing,
      EditScope.all,
    ];
  }

  /// Turns the occurrence that the rule puts on [date] into [edited].
  ///
  /// Pass [recurrence] only when the editor shows it: `null` stops the
  /// repeating and leaves the edited occurrence on its own. Changing the rule
  /// for [EditScope.thisOne] is an [ArgumentError].
  ///
  /// Returns `null` when the changed rule would leave no occurrence at all,
  /// also when it leaves only cancelled ones.
  AgendaPlan? edit(
    LogicalDate date,
    AppointmentDetails edited, {
    required EditScope scope,
    Object? recurrence = unset,
  }) {
    _checkDate(date);
    final newRule = identical(recurrence, unset) ? series.recurrence : recurrence as Recurrence?;
    if (series.repeats && scope == EditScope.thisOne) {
      if (newRule != series.recurrence) {
        throw ArgumentError.value(scope, 'scope', 'a new rule cannot apply to one occurrence');
      }
      return _editOne(date, edited);
    }
    if (scope == EditScope.thisAndFollowing && date != series.dates.first) {
      final ended = _endedBefore(date);
      final splits = _hasOccurrence(ended.dates, _exceptions);
      final late = _split(date, id: splits ? newId() : series.id);
      final AgendaPlan? rest;
      if (newRule == series.recurrence) {
        rest = _editAll(late.series, late.exceptions, date, edited, late.series.recurrence);
      } else {
        // The user saw the count of the whole series; the later half gets
        // what the earlier one leaves of it.
        final used = series.recurrence?.count == null ? 0 : series.dates.countBefore(date);
        final count = newRule?.count;
        if (count != null && count <= used) return null;
        final rule = count == null ? newRule : newRule!.copyWith(count: count - used);
        rest = _editAll(late.series, late.exceptions, date, edited, rule);
      }
      if (rest == null) return null;
      return AgendaPlan(
        series: <AppointmentSeries>[if (splits) ended, ...rest.series],
        exceptions: _combined(<AppointmentException>[
          if (!splits)
            for (final exception in _exceptions.values)
              if (exception.date.isBefore(date)) exception.copyWith(updatedAt: now, deletedAt: now),
          ...late.moved,
        ], rest.exceptions),
      );
    }
    return _editAll(series, _exceptions, date, edited, newRule);
  }

  /// Removes the occurrence that the rule puts on [date], and with a wider
  /// [scope] the later ones or the whole series. A series left without any
  /// occurrence is deleted.
  AgendaPlan delete(LogicalDate date, {required EditScope scope}) {
    _checkDate(date);
    if (!series.repeats ||
        scope == EditScope.all ||
        (scope == EditScope.thisAndFollowing && date == series.dates.first)) {
      return _deleteSeries();
    }
    if (scope == EditScope.thisOne) {
      final cancelled = _exceptionOn(date, null);
      final left = <LogicalDate, AppointmentException>{..._exceptions, date: cancelled};
      return _hasOccurrence(series.dates, left)
          ? AgendaPlan(exceptions: <AppointmentException>[cancelled])
          : _deleteSeries();
    }
    final ended = _endedBefore(date);
    if (!_hasOccurrence(ended.dates, _exceptions)) return _deleteSeries();
    return AgendaPlan(
      series: <AppointmentSeries>[ended],
      exceptions: <AppointmentException>[
        for (final exception in _exceptions.values)
          if (!exception.date.isBefore(date)) exception.copyWith(updatedAt: now, deletedAt: now),
      ],
    );
  }

  void _checkDate(LogicalDate date) {
    if (!series.dates.includes(date)) {
      throw ArgumentError.value(date, 'date', 'the series has no occurrence there');
    }
  }

  AgendaPlan _editOne(LogicalDate date, AppointmentDetails edited) {
    final change = AppointmentChange.between(series.detailsOn(date), edited);
    final existing = _exceptions[date];
    if (change.isEmpty) {
      return AgendaPlan(
        exceptions: <AppointmentException>[
          if (existing != null) existing.copyWith(updatedAt: now, deletedAt: now),
        ],
      );
    }
    if (existing != null && existing.change == change) return const AgendaPlan();
    return AgendaPlan(exceptions: <AppointmentException>[_exceptionOn(date, change)]);
  }

  AppointmentException _exceptionOn(LogicalDate date, AppointmentChange? change) =>
      _exceptions[date]?.copyWith(change: change, updatedAt: now) ??
      AppointmentException(
        id: newId(),
        seriesId: series.id,
        date: date,
        change: change,
        createdAt: now,
        updatedAt: now,
      );

  /// Deleting leaves the exceptions in place, so that undoing is one stamp.
  AgendaPlan _deleteSeries() => AgendaPlan(
    series: <AppointmentSeries>[series.copyWith(updatedAt: now, deletedAt: now)],
  );

  AppointmentSeries _endedBefore(LogicalDate date) =>
      series.withDates(series.dates.endingBefore(date), updatedAt: now);

  /// The half of the series from [date] on, as a series of its own that has
  /// taken over the later exceptions. It gets a new [id], or keeps the old
  /// one when every earlier occurrence is cancelled and nothing would be left
  /// of the first half.
  ({
    AppointmentSeries series,
    Map<LogicalDate, AppointmentException> exceptions,
    List<AppointmentException> moved,
  })
  _split(LogicalDate date, {required String id}) {
    final half = series
        .withDates(series.dates.startingAt(date), updatedAt: now)
        .copyWith(id: id, createdAt: id == series.id ? null : now);
    final exceptions = <LogicalDate, AppointmentException>{
      for (final exception in _exceptions.values)
        if (!exception.date.isBefore(date))
          exception.date: exception.copyWith(seriesId: id, updatedAt: now),
    };
    return (series: half, exceptions: exceptions, moved: exceptions.values.toList());
  }

  /// [later] over [earlier], record by record.
  static List<AppointmentException> _combined(
    List<AppointmentException> earlier,
    List<AppointmentException> later,
  ) => <String, AppointmentException>{
    for (final exception in earlier) exception.id: exception,
    for (final exception in later) exception.id: exception,
  }.values.toList();

  AgendaPlan? _editAll(
    AppointmentSeries target,
    Map<LogicalDate, AppointmentException> exceptions,
    LogicalDate date,
    AppointmentDetails edited,
    Recurrence? rule,
  ) {
    final base = target.detailsOn(date);
    final shown = exceptions[date]?.change?.applyTo(base) ?? base;
    final changed = AppointmentChange.between(shown, edited);

    if (rule == null) {
      // What is left is the one occurrence the user was looking at.
      return AgendaPlan(
        series: <AppointmentSeries>[
          target.copyWith(details: edited, recurrence: null, anchor: null, updatedAt: now),
        ],
        exceptions: <AppointmentException>[
          for (final exception in exceptions.values)
            exception.copyWith(updatedAt: now, deletedAt: now),
        ],
      );
    }

    final move = target.dates.moved(date, changed.time?.firstDate ?? date);
    final dates = (rule == target.recurrence ? move.dates : _withRule(target, move.dates, rule))
        .aligned();
    if (dates == null) return null;

    final time = changed.time ?? target.details.time;
    final next = target
        .copyWith(details: changed.applyTo(target.details).copyWith(time: time))
        .withDates(dates, updatedAt: now);
    final carried = _carried(exceptions, date, dates, move, changed);
    final live = Agenda.exceptionsBySeries(<AppointmentException>[
      ...carried,
      for (final exception in exceptions.values)
        if (!carried.any((other) => other.id == exception.id)) exception,
    ])[target.id];
    if (!_hasOccurrence(dates, live ?? const <LogicalDate, AppointmentException>{})) return null;
    return AgendaPlan(series: <AppointmentSeries>[next], exceptions: carried);
  }

  /// [moved] under the changed [rule]. When only the end changed, the pattern
  /// stays where it is; a new pattern starts from the first date.
  SeriesDates _withRule(AppointmentSeries target, SeriesDates moved, Recurrence rule) {
    final before = target.recurrence;
    final after = moved.recurrence;
    final samePattern =
        before != null &&
        after != null &&
        before.copyWith(until: null, count: null) == rule.copyWith(until: null, count: null);
    return samePattern
        ? SeriesDates(
            first: moved.first,
            anchor: moved.anchor,
            recurrence: after.copyWith(until: rule.until, count: rule.count),
          )
        : SeriesDates(first: moved.first, recurrence: rule);
  }

  /// The [exceptions] after the series changed: moved with their dates,
  /// without the values the edit replaced, and deleted when nothing is left
  /// of them. Only those that differ from before are returned.
  ///
  /// A moved weekday can land on another chosen one. Where the occurrence
  /// that was [edited] lands, only its own exception may stay.
  List<AppointmentException> _carried(
    Map<LogicalDate, AppointmentException> exceptions,
    LogicalDate edited,
    SeriesDates dates,
    SeriesMove move,
    AppointmentChange changed,
  ) {
    final result = <AppointmentException>[];
    final taken = <LogicalDate>{move.map(edited)};
    for (final exception in exceptions.values) {
      final date = move.map(exception.date);
      final change = exception.change?.without(changed);
      final keeps = change == null || !change.isEmpty;
      if (!keeps || !dates.includes(date) || !(taken.add(date) || exception.date == edited)) {
        result.add(exception.copyWith(updatedAt: now, deletedAt: now));
      } else if (date != exception.date || change != exception.change) {
        result.add(exception.copyWith(date: date, change: change, updatedAt: now));
      }
    }
    return result;
  }

  static bool _hasOccurrence(SeriesDates dates, Map<LogicalDate, AppointmentException> exceptions) {
    if (dates.isEndless) return true;
    final last = dates.last;
    if (last == null) return false;
    return dates
        .between(dates.first, last)
        .any((date) => !(exceptions[date]?.isCancelled ?? false));
  }
}
