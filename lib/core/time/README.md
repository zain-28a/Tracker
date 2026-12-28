# core/time

Time is injected, and "a day" is the owner's logical day (05:00 to 05:00 by default).

- `clock.dart`: `Clock` (`now()`), `SystemClock`, `FixedClock` for tests (`time`, `advance`).
- `logical_day.dart`
  - `LogicalDate`: a calendar date with no time; `addDays`, `next`, `previous`,
    `differenceInDays`, `weekday`, `key` (yyyymmdd), `parse` and `toString` (yyyy-MM-dd).
  - `LogicalDay({startHour = 5})`: `dateOf(instant)`, `startOf(date)`, `endOf(date)` (exclusive),
    `lengthOf`, `contains`, `today(clock)`, `fractionOf`, `range(first, last)`, `lastDays`.

Never call `DateTime.now()` in app code: take the `Clock` from `AppScope`. Never derive "today"
from a `DateTime`'s own year, month and day: ask `LogicalDay.dateOf`.
