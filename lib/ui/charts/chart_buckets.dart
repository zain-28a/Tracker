import '../../core/time/logical_day.dart';

/// How many days one mark of a chart stands for.
enum BucketSize {
  /// One mark per day.
  day,

  /// One mark per calendar week.
  week,

  /// One mark per calendar month.
  month;

  /// The size that keeps a chart of [days] days readable: days up to about a
  /// month and a half, weeks up to seven months, then months.
  static BucketSize forDays(int days) => days <= 45
      ? BucketSize.day
      : days <= 215
      ? BucketSize.week
      : BucketSize.month;
}

/// One mark of a chart: the days it covers and the values logged on them.
class DateBucket {
  /// A bucket from [first] to [last], both included.
  const DateBucket({
    required this.first,
    required this.last,
    required this.sum,
    required this.count,
  });

  /// The first day covered.
  final LogicalDate first;

  /// The last day covered.
  final LogicalDate last;

  /// The sum of the values.
  final double sum;

  /// How many days had a value.
  final int count;

  /// The mean over the days that had a value, or `null` when none had one.
  double? get mean => count == 0 ? null : sum / count;

  /// The sum, or `null` when no day had a value: nothing logged is not zero.
  double? get total => count == 0 ? null : sum;
}

/// Groups daily [values] into buckets that cover [first] to [last].
///
/// Weeks start on [firstWeekday] (1 is Monday). The first and last bucket are
/// cut to the range. Buckets without values are kept, so time stays evenly
/// spaced. Non-finite values are ignored.
List<DateBucket> bucketByDate(
  Map<LogicalDate, double> values, {
  required LogicalDate first,
  required LogicalDate last,
  required BucketSize size,
  int firstWeekday = kWeekStart,
}) {
  final buckets = <DateBucket>[];
  var start = first;
  while (!start.isAfter(last)) {
    var end = switch (size) {
      BucketSize.day => start,
      BucketSize.week => start.addDays(6 - (start.weekday - firstWeekday + 7) % 7),
      BucketSize.month => LogicalDate(start.year, start.month + 1, 0),
    };
    if (end.isAfter(last)) end = last;
    var sum = 0.0;
    var count = 0;
    for (var date = start; !date.isAfter(end); date = date.next) {
      final value = values[date];
      if (value == null || !value.isFinite) continue;
      sum += value;
      count++;
    }
    buckets.add(DateBucket(first: start, last: end, sum: sum, count: count));
    start = end.next;
  }
  return buckets;
}
