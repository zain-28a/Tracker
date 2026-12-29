# features/shell

- `app_shell.dart`: `AppShell`, the frame of the app: glass top bar, tab content, glass bottom bar, back handling.
  It reads the tabs' scrolling to tell each bar whether content lies beneath it. Tapping the current tab
  returns its screen to the top, so a tab's main scroll view should not bring its own controller.
- `shell_destinations.dart`: `ShellTab`, the tabs with their names and their outlined and filled icons.
- `shell_scope.dart`: `ShellScope`, through which a screen opens a part of the Library.
- `shell_metrics.dart`: `ShellMetrics`, the padding and maximum width of a tab's content.
- `widgets/shell_pager.dart`: `ShellPagerController`, where the row of screens stands (the one source of
  truth for finger, taps and bar), and `ShellPager`, the screens side by side.
- `widgets/shell_tab_bar.dart`: the tabs and the dark behind them. Data-driven: give it `ShellDestination`s.
- `widgets/shell_tab_layout.dart`: how much room each tab takes at a live position, plain arithmetic.
- `widgets/shell_tab_pill.dart`: the lit mark of the open tab, fed by position and speed alone so that
  another one can take its place (owner decision 57).
- `widgets/shell_bubble.dart`: that other mark, a bubble of liquid glass (`LiquidLens`) over the tabs, which
  a finger can take hold of. The setting `BarIndicator` chooses between the two.
- `widgets/shell_sidebar.dart`: the laptop's navigation, from `ShellMetrics.sidebarFrom` up.
- `widgets/live_timer_pill.dart`: the live timers in the top bar, on every tab but Today.
- `widgets/add_button.dart`, `widgets/wordmark.dart`: what sits on the bars. The settings button is
  in the right corner of the top bar (owner decision 63).
- `l10n/`: strings, prefix `shell`.
