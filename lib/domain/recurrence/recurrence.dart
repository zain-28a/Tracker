import '../../core/time/logical_day.dart';
import '../models/json.dart';

/// What a [Recurrence] counts in.
enum RecurrenceUnit {
  /// Every N days.
  day,

  /// Every N weeks, on one or more weekdays.
  week,

  /// Every N months, on the start's day of the month.
  month,

  /// Every N years, on the start's day and month.
  year,
}

/// How something repeats: every [interval] days, weeks, months or years.
///
/// The rule does not hold its own start; every question takes the `start`
/// it is counted from. The occurrences are the dates on or after `start` that
/// match the pattern:
///
/// - **day, month, year**: `start` itself, then every [interval] units. A
///   month too short for the start's day uses its last day (31 January, 28
///   February, 31 March), and 29 February falls on the 28th in common years.
/// - **week**: every day of [weekdays] in every [interval]th week, where weeks
///   begin on [kWeekStart] and the first is the one that holds `start`. When
///   [weekdays] is empty the start's own weekday is used. `start` is an
///   occurrence only if its weekday is chosen.
///
/// The series ends after [until] (included), after [count] occurrences, or
/// never. If both are set, whichever comes first ends it.
class Recurrence {
  /// Creates a rule. [weekdays] are numbered as in [DateTime] (Monday is 1,
  /// Sunday is 7) and only matter for [RecurrenceUnit.week].
  const Recurrence({
    required this.unit,
    this.interval = 1,
    this.weekdays = const <int>{},
    this.until,
    this.count,
  }) : assert(interval >= 1 && interval <= maxInterval),
       assert(count == null || count >= 1);

  /// Reads a rule written by [toJson].
  factory Recurrence.fromJson(Map<String, Object?> json) => Recurrence.read(JsonReader(json));

  /// Reads a rule from inside another record, so that errors carry the path.
  factory Recurrence.read(JsonReader json) {
    final unit = json.enumValue('unit', RecurrenceUnit.values);
    final interval = json.optInteger('interval') ?? 1;
    final weekdays = json.list('weekdays', (value, path) {
      if (value is int && value >= DateTime.monday && value <= DateTime.sunday) return value;
      throw ModelFormatException(path, 'expected a weekday number');
    }).toSet();
    final count = json.optInteger('count');
    if (interval < 1 || interval > maxInterval || (count != null && count < 1)) {
      throw ModelFormatException(json.path, 'recurrence is out of range');
    }
    return Recurrence(
      unit: unit,
      interval: interval,
      weekdays: weekdays,
      until: json.optDate('until'),
      count: count,
    );
  }

  /// The largest [interval] accepted.
  static const int maxInterval = 999;

  /// The unit of [interval].
  final RecurrenceUnit unit;

  /// How many units lie between repeats, from 1.
  final int interval;

  /// The chosen weekdays of a weekly rule; empty means the start's weekday.
  final Set<int> weekdays;

  /// The last date an occurrence may fall on, or `null`.
  final LogicalDate? until;

  /// How many occurrences there are in all, or `null`.
  final int? count;

  /// Whether the series goes on for ever.
  bool get isEndless => until == null && count == null;

  /// The occurrences between [from] and [to], both included, in order, of
  /// the series that begins at [start]. Lazy, and as quick for a window years
  /// after [start] as for one beside it.
  Iterable<LogicalDate> occurrences(
    LogicalDate start, {
    required LogicalDate from,
    required LogicalDate to,
  }) sync* {
    final series = _Series(this, start);
    for (var i = series.firstIndexFrom(from); ; i++) {
      final date = series.at(i);
      if (date == null || date.isAfter(to)) return;
      yield date;
    }
  }

  /// The first occurrence strictly after [after] of the series that begins at
  /// [start], or `null` when the series has ended.
  LogicalDate? next(LogicalDate start, LogicalDate after) {
    final series = _Series(this, start);
    return series.at(series.firstIndexFrom(after.next));
  }

  /// Whether [date] is an occurrence of the series that begins at [start].
  bool includes(LogicalDate start, LogicalDate date) =>
      occurrences(start, from: date, to: date).isNotEmpty;

  /// How many occurrences fall before [date]. When a counted series is split
  /// at [date], the second half keeps `count - countBefore(start, date)`.
  int countBefore(LogicalDate start, LogicalDate date) {
    final series = _Series(this, start);
    var index = series.firstIndexFrom(date);
    if (count != null && index > count!) index = count!;
    final end = until;
    if (end != null && end.isBefore(date)) {
      final untilEnd = series.firstIndexFrom(end.next);
      if (untilEnd < index) index = untilEnd;
    }
    return index;
  }

  /// A copy with changes. Pass `null` for [until] or [count] to clear it.
  Recurrence copyWith({
    RecurrenceUnit? unit,
    int? interval,
    Set<int>? weekdays,
    Object? until = unset,
    Object? count = unset,
  }) => Recurrence(
    unit: unit ?? this.unit,
    interval: interval ?? this.interval,
    weekdays: weekdays ?? this.weekdays,
    until: identical(until, unset) ? this.until : until as LogicalDate?,
    count: identical(count, unset) ? this.count : count as int?,
  );

  /// The rule for the same dates moved by [days]: its weekdays and [until]
  /// move, and the start it is asked with has to move along.
  Recurrence shiftedDays(int days) => copyWith(
    weekdays: <int>{
      for (final weekday in weekdays) (weekday - 1 + days) % DateTime.daysPerWeek + 1,
    },
    until: until?.addDays(days),
  );

  /// The rule as JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'unit': unit.name,
    'interval': interval,
    if (weekdays.isNotEmpty) 'weekdays': weekdays.toList()..sort(),
    if (until != null) 'until': until.toString(),
    if (count != null) 'count': count,
  };

  @override
  bool operator ==(Object other) =>
      other is Recurrence &&
      other.unit == unit &&
      other.interval == interval &&
      other.until == until &&
      other.count == count &&
      other.weekdays.length == weekdays.length &&
      other.weekdays.containsAll(weekdays);

  @override
  int get hashCode => Object.hash(unit, interval, until, count, Object.hashAllUnordered(weekdays));

  @override
  String toString() => 'Recurrence(${toJson()})';
}

/// One rule applied to one start: a strictly increasing list of dates that
/// can be read at any index without walking there.
class _Series {
  _Series(this.rule, this.start) {
    if (rule.unit != RecurrenceUnit.week) return;
    final days = rule.weekdays.isEmpty ? <int>{start.weekday} : rule.weekdays;
    _offsets = days.map(_weekOffset).toList()..sort();
    _skipped = _offsets.where((offset) => offset < _weekOffset(start.weekday)).length;
  }

  final Recurrence rule;
  final LogicalDate start;

  /// The chosen weekdays as days after the start of the week, in order.
  List<int> _offsets = const <int>[];

  /// How many chosen weekdays of the first week fall before [start].
  int _skipped = 0;

  static int _weekOffset(int weekday) => (weekday - kWeekStart) % DateTime.daysPerWeek;

  /// The occurrence at [index] (from 0), or `null` past the end.
  LogicalDate? at(int index) {
    if (rule.count != null && index >= rule.count!) return null;
    final date = _unbounded(index);
    return rule.until != null && date.isAfter(rule.until!) ? null : date;
  }

  /// The smallest index whose date is on or after [date], ignoring the end.
  int firstIndexFrom(LogicalDate date) {
    if (!_unbounded(0).isBefore(date)) return 0;
    var low = 0;
    var high = 1;
    while (_unbounded(high).isBefore(date)) {
      low = high;
      high *= 2;
    }
    while (high - low > 1) {
      final middle = (low + high) ~/ 2;
      if (_unbounded(middle).isBefore(date)) {
        low = middle;
      } else {
        high = middle;
      }
    }
    return high;
  }

  LogicalDate _unbounded(int index) => switch (rule.unit) {
    RecurrenceUnit.day => start.addDays(index * rule.interval),
    RecurrenceUnit.week => _weekly(index + _skipped),
    RecurrenceUnit.month => _monthsLater(index * rule.interval),
    RecurrenceUnit.year => _monthsLater(index * rule.interval * DateTime.monthsPerYear),
  };

  LogicalDate _weekly(int slot) {
    final weeks = slot ~/ _offsets.length * rule.interval;
    final offset = _offsets[slot % _offsets.length];
    return start.addDays(weeks * DateTime.daysPerWeek + offset - _weekOffset(start.weekday));
  }

  LogicalDate _monthsLater(int months) {
    final lastDay = LogicalDate(start.year, start.month + months + 1, 0).day;
    final day = start.day < lastDay ? start.day : lastDay;
    return LogicalDate(start.year, start.month + months, day);
  }
}
