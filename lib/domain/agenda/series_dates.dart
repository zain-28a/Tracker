import '../../core/time/logical_day.dart';
import '../recurrence/recurrence.dart';

/// The dates a series of appointments falls on.
///
/// [recurrence] is read as the user sees it: its count starts at [first].
/// [anchor] is the date the pattern itself is counted from. The two differ
/// only after a monthly or yearly series is split on a shortened month: the
/// half that begins on 28 February still belongs to the 31st, so its anchor
/// stays on the 31st of an earlier month.
class SeriesDates {
  /// Creates the dates of a series. Without a [recurrence] it is one date.
  SeriesDates({required this.first, LogicalDate? anchor, this.recurrence})
    : anchor = anchor ?? first;

  /// The first date.
  final LogicalDate first;

  /// The date the pattern is counted from, never after [first].
  final LogicalDate anchor;

  /// How it repeats, or `null` when it does not.
  final Recurrence? recurrence;

  /// The rule to ask with [anchor] as its start: a count also covers the
  /// pattern's dates from [anchor] to [first].
  late final Recurrence? _rule = _anchoredRule();

  Recurrence? _anchoredRule() {
    final rule = recurrence;
    final count = rule?.count;
    if (rule == null || count == null || anchor == first) return rule;
    final earlier = rule.copyWith(count: null, until: null).countBefore(anchor, first);
    return rule.copyWith(count: count + earlier);
  }

  /// Whether the series never ends.
  bool get isEndless => recurrence?.isEndless ?? false;

  /// Whether [date] is one of the dates.
  bool includes(LogicalDate date) {
    final rule = _rule;
    if (rule == null) return date == first;
    return !date.isBefore(first) && rule.includes(anchor, date);
  }

  /// The dates from [from] to [to], both included, in order.
  Iterable<LogicalDate> between(LogicalDate from, LogicalDate to) {
    final rule = _rule;
    if (rule == null) {
      return <LogicalDate>[if (!first.isBefore(from) && !first.isAfter(to)) first];
    }
    return rule.occurrences(anchor, from: from.isBefore(first) ? first : from, to: to);
  }

  /// How many of the dates are before [date].
  int countBefore(LogicalDate date) {
    if (!date.isAfter(first)) return 0;
    final rule = _rule;
    if (rule == null) return 1;
    return rule.countBefore(anchor, date) - rule.countBefore(anchor, first);
  }

  /// The last date, or `null` when the series is endless or has no dates.
  LogicalDate? get last {
    final rule = _rule;
    if (rule == null) return first;
    if (rule.isEndless) return null;
    final until = rule.until;
    if (until == null) {
      return rule.occurrences(anchor, from: first, to: _farthest).lastOrNull;
    }
    // Look back from the end in growing steps rather than walk the series.
    for (var days = DateTime.daysPerWeek; ; days *= 4) {
      final from = until.addDays(-days);
      final found = between(from, until).lastOrNull;
      if (found != null || !from.isAfter(first)) return found;
    }
  }

  static final LogicalDate _farthest = LogicalDate(9999, 12, 31);

  /// The same series with [first] moved on to the first date the rule really
  /// falls on: a Monday start with "every Tuesday" begins on the Tuesday.
  /// `null` when there is no such date.
  SeriesDates? aligned() {
    final rule = _rule;
    if (rule == null || includes(first)) return this;
    final next = rule.next(anchor, first);
    return next == null ? null : SeriesDates(first: next, anchor: anchor, recurrence: recurrence);
  }

  /// The part of the series before [date], which must come after [first].
  SeriesDates endingBefore(LogicalDate date) => SeriesDates(
    first: first,
    anchor: anchor,
    recurrence: recurrence?.copyWith(until: date.previous, count: null),
  );

  /// The part of the series from [date], one of its dates, on.
  SeriesDates startingAt(LogicalDate date) {
    final rule = recurrence;
    final count = rule?.count;
    return SeriesDates(
      first: date,
      anchor: _keepsDayOfMonth ? anchor : date,
      recurrence: count == null ? rule : rule!.copyWith(count: count - countBefore(date)),
    );
  }

  bool get _keepsDayOfMonth =>
      recurrence?.unit == RecurrenceUnit.month || recurrence?.unit == RecurrenceUnit.year;

  /// Moves the whole series the way its date [from] was moved to [to].
  ///
  /// - Daily rules shift by the same number of days.
  /// - Weekly rules move that weekday and leave the other chosen ones: with
  ///   Monday and Wednesday, dragging a Monday to Tuesday gives Tuesday and
  ///   Wednesday.
  /// - Monthly and yearly rules take the new day of the month.
  ///
  /// The end of the series moves along, so no occurrence is cut off.
  SeriesMove moved(LogicalDate from, LogicalDate to) {
    final rule = recurrence;
    if (from == to) return SeriesMove(this, (date) => date);
    if (rule == null) return SeriesMove(SeriesDates(first: to), (_) => to);
    return switch (rule.unit) {
      RecurrenceUnit.day => _movedDays(rule, to.differenceInDays(from)),
      RecurrenceUnit.week => _movedWeekday(rule, from, to),
      RecurrenceUnit.month || RecurrenceUnit.year => _movedMonths(rule, from, to),
    };
  }

  SeriesMove _movedDays(Recurrence rule, int days) {
    LogicalDate map(LogicalDate date) => date.addDays(days);
    return SeriesMove(
      SeriesDates(first: map(first), recurrence: _withEnd(rule, map(last ?? first))),
      map,
    );
  }

  SeriesMove _movedWeekday(Recurrence rule, LogicalDate from, LogicalDate to) {
    final days = to.differenceInDays(from);
    // When the date leaves its week, a rule of every second week or more has
    // to follow into the right weeks.
    final weeks = _weekStart(to).differenceInDays(_weekStart(from)) ~/ DateTime.daysPerWeek;
    final others = weeks.remainder(rule.interval) * DateTime.daysPerWeek;
    LogicalDate map(LogicalDate date) => date.addDays(date.weekday == from.weekday ? days : others);

    final weekdays = rule.weekdays.isEmpty
        ? rule.weekdays
        : <int>{
            for (final day in rule.weekdays)
              if (day != from.weekday) day,
            to.weekday,
          };
    // Weekdays can move past each other, so the new ends are looked for among
    // one full round of the pattern, which holds every chosen weekday once.
    final round = rule.interval * DateTime.daysPerWeek - 1;
    final newFirst = between(first, first.addDays(round)).map(map).fold(map(first), _earlier);
    final end = last;
    final newLast = end == null
        ? newFirst
        : between(end.addDays(-round), end).map(map).fold(map(end), _later);
    final open = rule.copyWith(weekdays: weekdays, until: null, count: null);
    return SeriesMove(
      SeriesDates(
        first: newFirst,
        recurrence: open.copyWith(
          until: rule.until == null ? null : newLast,
          count: rule.count == null ? null : open.countBefore(newFirst, newLast.next),
        ),
      ),
      map,
    );
  }

  SeriesMove _movedMonths(Recurrence rule, LogicalDate from, LogicalDate to) {
    final months = (to.year - from.year) * DateTime.monthsPerYear + to.month - from.month;
    LogicalDate map(LogicalDate date) => _dayInMonth(date.year, date.month + months, to.day);

    // The anchor has to hold the new day in full; a shorter month would pull
    // every later date down with it. Step back through the pattern to find one.
    final step = rule.interval * (rule.unit == RecurrenceUnit.year ? DateTime.monthsPerYear : 1);
    var newAnchor = map(anchor);
    for (var i = 1; i <= 12 && newAnchor.day != to.day; i++) {
      final earlier = _dayInMonth(anchor.year, anchor.month + months - i * step, to.day);
      if (earlier.day == to.day) newAnchor = earlier;
    }
    return SeriesMove(
      SeriesDates(
        first: map(first),
        anchor: newAnchor,
        recurrence: _withEnd(rule, map(last ?? first)),
      ),
      map,
    );
  }

  static Recurrence _withEnd(Recurrence rule, LogicalDate last) =>
      rule.until == null ? rule : rule.copyWith(until: last);

  static LogicalDate _dayInMonth(int year, int month, int day) {
    final lastDay = LogicalDate(year, month + 1, 0).day;
    return LogicalDate(year, month, day < lastDay ? day : lastDay);
  }

  static LogicalDate _weekStart(LogicalDate date) =>
      date.addDays(-((date.weekday - kWeekStart) % DateTime.daysPerWeek));

  static LogicalDate _earlier(LogicalDate a, LogicalDate b) => b.isBefore(a) ? b : a;

  static LogicalDate _later(LogicalDate a, LogicalDate b) => b.isAfter(a) ? b : a;

  @override
  bool operator ==(Object other) =>
      other is SeriesDates &&
      other.first == first &&
      other.anchor == anchor &&
      other.recurrence == recurrence;

  @override
  int get hashCode => Object.hash(first, anchor, recurrence);

  @override
  String toString() => 'SeriesDates($first, anchor: $anchor, $recurrence)';
}

/// A series after a move, and where each of its old dates went.
class SeriesMove {
  /// Creates the result of a move.
  const SeriesMove(this.dates, this.map);

  /// The dates after the move.
  final SeriesDates dates;

  /// The new place of an old date. The result may no longer be a date of the
  /// series; check with [SeriesDates.includes].
  final LogicalDate Function(LogicalDate date) map;
}
