# features/today

- `today_screen.dart`: `TodayScreen`, the layout (one column, or two on a wide screen) and what the taps do.
- `today_controller.dart`: `TodayController`, follows the data and moves on when a new logical day starts.
- `today_snapshot.dart`: `TodaySnapshot` and `TodayItem`: which trackers belong to the day, the week's
  adherence, the bars of the day strip, and the quick action of each row. No widgets.
- `today_actions.dart`: `TodayActions`, the one-tap entries, in order and each with its undo. The timer goes
  through `features/entry/timer/`.
- `today_planning.dart`: `TodayPlanning`, the plan, the appointments, the tasks left over and the
  live timers.
- `today_format.dart`: `TodayFormat`, values as localised text.
- `widgets/`: `PlanSection`, `AppointmentsSection`, `TodayHero`, `TimerStack` over `TimerTile`, `TodayRow`, `SpringReveal` (a tile that comes and goes) and
  `BoardEntrance` (the first appearance).
- `l10n/`: strings, prefixes `today` and `plan`.
