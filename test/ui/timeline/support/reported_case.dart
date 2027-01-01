import 'package:disciline/ui/timeline/timeline.dart';

/// A Friday afternoon from a screen recording in which lines changed shape and
/// names jumped while panning.
final DateTime reportedNow = DateTime(2027, 1, 1, 14, 49);

/// Overdue Physics with a deadline on Monday, Math moved to this evening,
/// Chemistry moved to tomorrow, and more on Monday.
TimelineData reportedCase() {
  TimelinePoint task(
    String title,
    DateTime start, {
    DateTime? from,
    int postponements = 0,
    DateTime? deadline,
    bool allDay = false,
    String? id,
  }) => TimelinePoint(
    id: id ?? title.toLowerCase(),
    title: title,
    kind: TimelinePointKind.task,
    start: start,
    allDay: allDay,
    originalStart: from,
    postponements: postponements,
    deadline: deadline,
  );
  return TimelineData(
    points: [
      task(
        'Physics',
        DateTime(2027, 1, 1, 13),
        from: DateTime(2026, 12, 31, 13),
        postponements: 1,
        deadline: DateTime(2027, 1, 4, 7),
      ),
      task('Math', DateTime(2027, 1, 1, 21), from: DateTime(2026, 12, 30, 21), postponements: 3),
      task(
        'Chemistry',
        DateTime(2027, 1, 2, 12),
        from: DateTime(2026, 12, 29, 12),
        postponements: 3,
        allDay: true,
        deadline: DateTime(2027, 1, 4, 7),
      ),
      task('Math', DateTime(2027, 1, 4, 13), id: 'math-2'),
      task('French', DateTime(2027, 1, 4, 13), deadline: DateTime(2027, 1, 6, 9)),
    ],
  );
}
