# Contracts: recurrence and quick add

Import paths are relative to `lib/`. Both are pure Dart.

## Recurrence: `domain/recurrence/recurrence.dart`

```dart
enum RecurrenceUnit { day, week, month, year }
class Recurrence {   // immutable, value equality
  const Recurrence({required RecurrenceUnit unit, int interval = 1 /* 1..999 */,
      Set<int> weekdays = const {} /* 1 = Monday, only for week */, LogicalDate? until, int? count});
  factory Recurrence.fromJson(Map<String, Object?> json);
  factory Recurrence.read(JsonReader json);   // nested in a record: errors carry the path
  Map<String, Object?> toJson();
  Iterable<LogicalDate> occurrences(LogicalDate start, {required LogicalDate from, required LogicalDate to});
  LogicalDate? next(LogicalDate start, LogicalDate after);    // strictly after; null = ended
  bool includes(LogicalDate start, LogicalDate date);
  int countBefore(LogicalDate start, LogicalDate date);       // for splitting a counted series
  bool get isEndless;
  Recurrence copyWith({...});   // null clears until and count
}
```

- The rule does not know its start. Always pass the series' **original** start, not the last
  occurrence: `count`, `interval` and "the 31st" are all counted from it.
- `from`, `to` and `until` are included.
- A weekly rule with weekdays has the start as an occurrence only if its weekday is chosen. If you
  need the first real date, ask `next(start, start.previous)`.
- Every second week is counted in weeks that begin on `kWeekStart`.
- Monthly and yearly dates clamp to the month's last day and recover afterwards.
