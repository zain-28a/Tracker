import '../../../domain/models/models.dart';
import 'analytics_period.dart';
import 'analytics_report.dart';

/// The one thing worth saying about a period. Each kind has its own sentence
/// in the strings.
sealed class Summary {
  const Summary();

  /// The most telling summary that [report] supports, or `null` when the data
  /// is too thin for any. Every candidate is a fact read from the report; the
  /// thresholds keep small wobbles and lone entries from being presented as
  /// news.
  static Summary? of(AnalyticsReport report) =>
      _allMet(report) ??
      _moreTime(report) ??
      _improved(report) ??
      _withinLimit(report) ??
      _bestDay(report) ??
      _strongest(report);

  /// Fewer days than this say nothing about a week, month or year.
  static const int minDays = 3;

  static Summary? _allMet(AnalyticsReport report) {
    final scheduled = report.trackers.where((t) => t.scheduledDays > 0).toList();
    if (scheduled.isEmpty || scheduled.any((t) => t.metDays < t.scheduledDays)) return null;
    if (report.period.kind == PeriodKind.day) {
      return scheduled.length < 2 ? null : AllMetInDay(scheduled.length);
    }
    final days = report.series.where((p) => p.value != null).length;
    // The year chart has one point per week, so three of them are plenty.
    return days < minDays ? null : const AllMet();
  }

  static Summary? _moreTime(AnalyticsReport report) {
    if (report.period.kind == PeriodKind.day) return null;
    MoreTime? best;
    for (final slice in report.trackers) {
      final tracker = slice.tracker;
      if (!(tracker.primaryField?.type.isTimed ?? false)) continue;
      // More of something the user is trying to limit is not good news.
      if (tracker.goal.type == GoalType.atMost || tracker.goal.type == GoalType.between) continue;
      final now = _timeOver(slice, report.period.first, report.period.lastUpTo(report.today));
      final before = _timeOver(slice, report.period.previous.first, report.period.previous.last);
      if (now.days < minDays || before.days < minDays) continue;
      final gain = now.seconds - before.seconds;
      if (gain < 3600 || gain < before.seconds * 0.1) continue;
      if (best == null || gain > best.gain.inSeconds) {
        best = MoreTime(tracker, Duration(seconds: gain.round()));
      }
    }
    return best;
  }

  static ({double seconds, int days}) _timeOver(
    TrackerSlice slice,
    LogicalDate first,
    LogicalDate last,
  ) {
    var seconds = 0.0;
    var days = 0;
    for (final day in slice.scorer.between(first, last)) {
      if (day.total == null || !(day.config?.primaryFieldType.isTimed ?? false)) continue;
      seconds += day.total!;
      days++;
    }
    return (seconds: seconds, days: days);
  }

  static Summary? _improved(AnalyticsReport report) {
    if (report.period.kind == PeriodKind.day) return null;
    Improved? best;
    for (final slice in report.trackers) {
      if (slice.scheduledDays < minDays || slice.previousScheduledDays < minDays) continue;
      // Starting to log at all is not a rise, and neither is one good day.
      if (slice.entryCount < minDays || slice.previousAdherence == 0) continue;
      final points = (slice.adherence! * 100).round() - (slice.previousAdherence! * 100).round();
      if (points >= 10 && (best == null || points > best.points)) {
        best = Improved(slice.tracker, points);
      }
    }
    return best;
  }

  static Summary? _withinLimit(AnalyticsReport report) {
    if (report.period.kind == PeriodKind.day) return null;
    WithinLimit? best;
    for (final slice in report.trackers) {
      if (slice.tracker.goal.type != GoalType.atMost) continue;
      if (slice.scheduledDays < minDays || slice.metDays * 2 <= slice.scheduledDays) continue;
      if (best == null || slice.metDays * best.days > best.met * slice.scheduledDays) {
        best = WithinLimit(slice.tracker, slice.metDays, slice.scheduledDays);
      }
    }
    return best;
  }

  static Summary? _bestDay(AnalyticsReport report) {
    final kind = report.period.kind;
    if (kind != PeriodKind.week && kind != PeriodKind.month) return null;
    final scored = report.series.where((p) => p.value != null).toList();
    if (scored.length <= minDays) return null;
    // The best of one active day is no comparison.
    if (scored.where((p) => p.value! > 0).length < minDays) return null;
    scored.sort((a, b) => b.value!.compareTo(a.value!));
    final best = scored.first;
    final percent = (best.value! * 100).round();
    if (percent < 50 || percent == (scored[1].value! * 100).round()) return null;
    if (best.value! - report.adherence! < 0.05) return null;
    return BestDay(best.first, percent);
  }

  static Summary? _strongest(AnalyticsReport report) {
    if (report.period.kind == PeriodKind.day) return null;
    final scored = report.trackers.where((t) => t.scheduledDays >= minDays).toList()
      ..sort((a, b) => b.adherence!.compareTo(a.adherence!));
    if (scored.length < 2) return null;
    int percent(TrackerSlice slice) => (slice.adherence! * 100).round();
    if (percent(scored[0]) < 50 || percent(scored[0]) == percent(scored[1])) return null;
    return Strongest(scored.first.tracker, percent(scored.first));
  }
}

/// Every goal of a single day was met.
class AllMetInDay extends Summary {
  /// Creates the summary.
  const AllMetInDay(this.goals);

  /// How many goals the day had.
  final int goals;
}

/// Every goal was met on every scheduled day.
class AllMet extends Summary {
  /// Creates the summary.
  const AllMet();
}

/// More time was logged for a tracker than in the period before.
class MoreTime extends Summary {
  /// Creates the summary.
  const MoreTime(this.tracker, this.gain);

  /// The tracker.
  final Tracker tracker;

  /// How much more.
  final Duration gain;
}

/// A tracker's adherence rose against the period before.
class Improved extends Summary {
  /// Creates the summary.
  const Improved(this.tracker, this.points);

  /// The tracker.
  final Tracker tracker;

  /// The rise in percentage points.
  final int points;
}

/// A tracker with an upper limit stayed within it on most days.
class WithinLimit extends Summary {
  /// Creates the summary.
  const WithinLimit(this.tracker, this.met, this.days);

  /// The tracker.
  final Tracker tracker;

  /// Days within the limit.
  final int met;

  /// Days scheduled.
  final int days;
}

/// One day stood out.
class BestDay extends Summary {
  /// Creates the summary.
  const BestDay(this.day, this.percent);

  /// The day.
  final LogicalDate day;

  /// Its adherence.
  final int percent;
}

/// The tracker with the highest adherence.
class Strongest extends Summary {
  /// Creates the summary.
  const Strongest(this.tracker, this.percent);

  /// The tracker.
  final Tracker tracker;

  /// Its adherence.
  final int percent;
}
