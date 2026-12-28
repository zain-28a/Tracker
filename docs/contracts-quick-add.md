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

## Quick add: `domain/quick_add/quick_add_parser.dart`

```dart
class QuickAddParser {
  const QuickAddParser({int dayStartHour = 5});
  QuickAddResult parse(String input, {required DateTime now, Set<String> dismissed = const {}});
}
class QuickAddResult {
  String input, title;             // title may be empty
  List<QuickAddToken> tokens;      // in typed order, never overlapping
  QuickAddMoment? start;           // work date of a task, start of an appointment
  Duration? duration;              // typed, or the length of "5 to 6pm"
  QuickAddMoment? deadline;
  Recurrence? recurrence;          // count it from start!.date
  List<String> tags;               // without '#', as typed, each once
  QuickAddPriority? priority;      // low, medium, high; named as in the spec
}
class QuickAddMoment {
  LogicalDate date;                // the logical day it belongs to
  int? minuteOfDay;                // 0..1439, wall clock; null = no time
  DateTime? instant;               // local; null = no time
  bool isApproximate;              // "tomorrow morning": a stand-in hour
  bool isHalfOfDayAssumed;         // "at 6": the parser chose am or pm
  bool isDateImplied;              // no day typed: the next time that hour comes
}
sealed class QuickAddToken { int start, end; String text, dismissalKey; QuickAddTokenKind kind; }
//   DateToken(date, dayPart?)  TimeToken(minuteOfDay, endMinuteOfDay?)  DurationToken(duration)
//   DeadlineToken(moment, isBefore)  RecurrenceToken(recurrence, dayPart?)
//   RecurrenceEndToken(until)  TagToken(tag)  PriorityToken(priority)
enum QuickAddTokenKind { date, time, duration, deadline, recurrence, tag, priority }
```

- **In the field**: call `parse` on every change with `clock.now()` and the day start setting, and
  highlight `[start, end)` of each token. It is synchronous and pure.
- **Dismissing**: keep a `Set<String>` beside the text; when the user dismisses a token add its
  `dismissalKey` and parse again. The key is made of the words, not their place, so it survives
  further typing. Clear the set when the field is cleared.
- **Show what was chosen.** When `isHalfOfDayAssumed` or `isApproximate` is true, show the
  resulting time beside the field. A task may prefer to store no time for an approximate moment.
- **Small hours**: `date` is the logical day. "5 January 3am" gives `date` 4 January and `instant`
  5 January 03:00; "Thursday 1 at night" gives Thursday and the early hours of Friday. Show the
  calendar date from `instant` when there is one.

### How wordings are read

| Typed | Meaning |
| --- | --- |
| "Thursday", «الخميس» | the next one; on a Thursday, a week later |
| "this Thursday", «هالخميس» | the next one, today included |
| "next Thursday" | the one in the next Sunday-based week |
| «الخميس الجاي» | the next one, as in speech |
| "next week", "next month" | the first day of it |
| "at 6" with no am or pm | 7 to 11 morning, 12 to 6 afternoon; if that has passed today, tonight |
| "before Thursday", "by Thursday" | the deadline is Thursday; `isBefore` tells them apart |
| "tomorrow evening" | dawn 5, morning 9, noon 12, afternoon 15, evening 18, night 21 |
| «لحد»، «حتى»، "until" and a date | the end of the repetition; with none, the Arabic is a deadline |

Left in the title because they are ambiguous or outside the model: bare numbers, "5/1" with no
«يوم», «بتاريخ» or weekday, two alternatives ("Friday or Saturday", "5pm or 6pm"), date ranges,
past dates, "every weekday", "every 8 hours", "weekly report", «ساعة» alone (also a watch), "30m",
«الحد» and «التلات» with nothing around them, `#5`, and anything in quotation marks.
