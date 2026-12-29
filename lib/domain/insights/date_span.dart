import '../../core/time/logical_day.dart';

/// A run of whole logical days, both ends included.
class DateSpan implements Comparable<DateSpan> {
  /// The days from [first] to [last].
  DateSpan(this.first, this.last)
    : assert(!last.isBefore(first), 'A span ends on or after its first day.');

  /// One day.
  DateSpan.day(LogicalDate day) : this(day, day);

  /// The week (Sunday to Saturday) that holds [date].
  factory DateSpan.weekOf(LogicalDate date) {
    final first = date.addDays(-((date.weekday - kWeekStart) % 7));
    return DateSpan(first, first.addDays(6));
  }

  /// The calendar month that holds [date].
  factory DateSpan.monthOf(LogicalDate date) =>
      DateSpan(LogicalDate(date.year, date.month, 1), LogicalDate(date.year, date.month + 1, 0));

  /// The first day.
  final LogicalDate first;

  /// The last day.
  final LogicalDate last;

  /// How many days it holds.
  int get length => last.differenceInDays(first) + 1;

  /// Every day, in order.
  Iterable<LogicalDate> get days sync* {
    for (var day = first; !day.isAfter(last); day = day.next) {
      yield day;
    }
  }

  /// Whether [date] is one of its days.
  bool contains(LogicalDate date) => !date.isBefore(first) && !date.isAfter(last);

  /// The part of it that is not after [today], or `null` when none is.
  DateSpan? upTo(LogicalDate today) {
    if (first.isAfter(today)) return null;
    return last.isAfter(today) ? DateSpan(first, today) : this;
  }

  /// The [count] days that end the day before it.
  DateSpan before(int count) => DateSpan(first.addDays(-count), first.previous);

  @override
  int compareTo(DateSpan other) => first.compareTo(other.first);

  @override
  bool operator ==(Object other) => other is DateSpan && other.first == first && other.last == last;

  @override
  int get hashCode => Object.hash(first, last);

  @override
  String toString() => '$first..$last';
}
