import '../../../core/time/logical_day.dart';

/// The units the axis can be divided into, coarse to fine.
enum TimelineUnit {
  /// Calendar years.
  year(365.25),

  /// January, April, July and October.
  quarter(91.3),

  /// Calendar months.
  month(30.44),

  /// Weeks, from the app's first day of the week.
  week(7),

  /// Logical days.
  day(1),

  /// 00:00 and 12:00.
  hour12(1 / 2),

  /// Every six hours.
  hour6(1 / 4),

  /// Every three hours.
  hour3(1 / 8),

  /// Every hour.
  hour(1 / 24),

  /// Every half hour.
  minute30(1 / 48),

  /// Every quarter of an hour. Marked, seldom named.
  minute15(1 / 96);

  const TimelineUnit(this.days);

  /// Its usual length in days.
  final double days;

  /// Whether it divides the day.
  bool get isClock => index >= hour12.index;
}

/// One division of the axis.
class AxisTick {
  /// Creates a tick of [unit] at [ms], which lasts until [endMs].
  const AxisTick(this.unit, this.ms, this.endMs, this.date);

  /// The coarsest unit that starts here.
  final TimelineUnit unit;

  /// Where the unit starts.
  final double ms;

  /// Where the next one starts.
  final double endMs;

  /// The calendar date of a day or longer, the clock time of anything
  /// shorter. For labels.
  final DateTime date;
}

/// Generates the divisions of the axis from the calendar, so that months keep
/// their lengths, days keep the logical day's boundary, and a change to or
/// from daylight saving time moves no label.
class AxisTicks {
  /// Uses [logicalDay] for where a day starts.
  const AxisTicks(this.logicalDay);

  /// The rule for day boundaries. Months and years start at the same hour.
  final LogicalDay logicalDay;

  /// The ticks of [unit] whose extent touches [fromMs]..[toMs].
  ///
  /// For clock units, an instant that also belongs to a coarser clock unit
  /// carries that coarser unit, so its label can stay while finer ones fade.
  List<AxisTick> of(TimelineUnit unit, double fromMs, double toMs) =>
      unit.isClock ? _clock(unit, fromMs, toMs) : _calendar(unit, fromMs, toMs);

  List<AxisTick> _calendar(TimelineUnit unit, double fromMs, double toMs) {
    var date = _floor(logicalDay.dateOf(_instant(fromMs)), unit);
    final ticks = <AxisTick>[];
    var start = _ms(logicalDay.startOf(date));
    while (start <= toMs) {
      final following = _following(date, unit);
      final end = _ms(logicalDay.startOf(following));
      ticks.add(AxisTick(unit, start, end, DateTime(date.year, date.month, date.day)));
      date = following;
      start = end;
    }
    return ticks;
  }

  List<AxisTick> _clock(TimelineUnit unit, double fromMs, double toMs) {
    final minutes = (unit.days * 1440).round();
    final from = _instant(fromMs);
    final ticks = <AxisTick>[];
    // Walk wall-clock times day by day: 24 and 25 hour days stay aligned.
    for (var day = 0; ; day++) {
      if (_ms(DateTime(from.year, from.month, from.day + day)) > toMs) return ticks;
      for (var minute = 0; minute < 1440; minute += minutes) {
        final at = DateTime(from.year, from.month, from.day + day, 0, minute);
        // A wall-clock time skipped in spring is pushed on by DateTime.
        if (at.hour * 60 + at.minute != minute) continue;
        final ms = _ms(at);
        final end = ms + minutes * 60000;
        if (end < fromMs) continue;
        if (ms > toMs) return ticks;
        ticks.add(AxisTick(_coarsestAt(minute), ms, end, at));
      }
    }
  }

  static TimelineUnit _coarsestAt(int minute) => switch (minute) {
    _ when minute % 720 == 0 => TimelineUnit.hour12,
    _ when minute % 360 == 0 => TimelineUnit.hour6,
    _ when minute % 180 == 0 => TimelineUnit.hour3,
    _ when minute % 60 == 0 => TimelineUnit.hour,
    _ when minute % 30 == 0 => TimelineUnit.minute30,
    _ => TimelineUnit.minute15,
  };

  static LogicalDate _floor(LogicalDate date, TimelineUnit unit) => switch (unit) {
    TimelineUnit.year => LogicalDate(date.year, 1, 1),
    TimelineUnit.quarter => LogicalDate(date.year, (date.month - 1) ~/ 3 * 3 + 1, 1),
    TimelineUnit.month => LogicalDate(date.year, date.month, 1),
    TimelineUnit.week => date.addDays(-((date.weekday - kWeekStart) % 7)),
    _ => date,
  };

  static LogicalDate _following(LogicalDate date, TimelineUnit unit) => switch (unit) {
    TimelineUnit.year => LogicalDate(date.year + 1, 1, 1),
    TimelineUnit.quarter => LogicalDate(
      date.month > 9 ? date.year + 1 : date.year,
      (date.month + 2) % 12 + 1,
      1,
    ),
    TimelineUnit.month => LogicalDate(
      date.month == 12 ? date.year + 1 : date.year,
      date.month % 12 + 1,
      1,
    ),
    TimelineUnit.week => date.addDays(7),
    _ => date.next,
  };

  static DateTime _instant(double ms) => DateTime.fromMillisecondsSinceEpoch(ms.floor());
  static double _ms(DateTime date) => date.millisecondsSinceEpoch.toDouble();
}
