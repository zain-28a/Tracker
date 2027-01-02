# screen_time

Time in apps, from Android's usage history (`UsageStatsManager`). Off until switched on in Settings,
and only on Android: elsewhere nothing of it is shown. The user allows usage access on a system page;
a sideloaded APK may first need "Allow restricted settings" on the app's info page, which the hint says.

- `screen_time_controller.dart`: `ScreenTimeController`, one for the app. It reads at start, on return
  and when the settings change, stores the daily totals and keeps today's apps in memory.
- `screen_time_section.dart`: `ScreenTimeSection`, the switch, the limit and the permission on Settings.
- `screen_time_tile.dart`: `ScreenTimeTile`, under Analytics, and the line on Today.
- `screen_time_screen.dart`: `ScreenTimeScreen`, the last seven days and today's apps.
- `screen_time_problem.dart`, `screen_time_text.dart`: what to say and how to write it.

## The daily limit

A day with a limit is scored as an "at most" goal is (within it 1, otherwise limit / total) and counts
in the overall adherence with the weight of one tracker: on Today, in analytics, the insights and the
reports. It is not a tracker: it is in no list, category or per-tracker streak.

- A day with no record or no limit counts neither way.
- Nor does a day on which a tracker linked to screen time was scored: the tracker counts instead.
- The limit of a day is the one in force then. A change holds from today; past days keep theirs.
- A day is read for the last time after it ends, and only if the history still reaches its start.
  Android keeps events for a few days, so a day not read in time keeps what was last read, or nothing.
- The record is kept when the switch is turned off; today then has no limit.

## Privacy

Which apps were used is never stored, exported, synced or logged. The daily totals are in
`screen_time.db` on the device, which Android's backup leaves out. The limit is an ordinary setting.
In a tracker the user links to screen time (`auto_fill/`), the daily total is an ordinary entry.
