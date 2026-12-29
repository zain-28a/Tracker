import '../../../core/time/logical_day.dart';
import 'timeline_viewport.dart';

/// Rounds the instant under the finger to a sensible step while a task is
/// dragged.
///
/// The step follows the zoom: the finest one that still takes [minStepPx] on
/// screen, so every tick is a distance the finger can aim at. From half a day
/// up, the task moves by whole days and keeps its time of day.
class DragSnap {
  /// Snaps inside [logicalDay]s.
  const DragSnap(this.logicalDay);

  /// The rule for day boundaries.
  final LogicalDay logicalDay;

  /// The least travel between two steps.
  static const double minStepPx = 9;

  static const List<int> _minutes = <int>[5, 15, 30, 60, 180];

  /// The step in minutes at [pxPerDay], or null for whole days.
  static int? stepMinutes(double pxPerDay) {
    for (final minutes in _minutes) {
      if (pxPerDay * minutes / 1440 >= minStepPx) return minutes;
    }
    return null;
  }

  /// The instant a task that was at [original] takes when it is dropped at
  /// [ms]. [wholeDays] forces day steps, for a task with a date only.
  DateTime snap(
    double ms, {
    required DateTime original,
    required double pxPerDay,
    bool wholeDays = false,
  }) {
    final at = DateTime.fromMillisecondsSinceEpoch(ms.round());
    final step = wholeDays ? null : stepMinutes(pxPerDay);
    if (step == null) {
      final from = logicalDay.dateOf(original);
      final days = logicalDay.dateOf(at).differenceInDays(from);
      return DateTime(
        original.year,
        original.month,
        original.day + days,
        original.hour,
        original.minute,
      );
    }
    final minutes = ((at.hour * 60 + at.minute + at.second / 60) / step).round() * step;
    return DateTime(at.year, at.month, at.day, 0, minutes);
  }

  /// How fast the view should follow a finger held at [x] near an edge, in
  /// pixels per second: 0 away from the edges, negative toward the past.
  static double edgeSpeed(double x, double width) {
    const zone = 52.0;
    const top = 560.0;
    if (x < zone) return -top * smoothRamp(x, zone, 0);
    if (x > width - zone) return top * smoothRamp(x, width - zone, width);
    return 0;
  }
}
