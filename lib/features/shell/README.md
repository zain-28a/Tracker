# features/shell

- `app_shell.dart`: `AppShell`, the frame of the app: glass top bar, tab content, glass bottom bar, back handling.
  It reads the tabs' scrolling to tell each bar whether content lies beneath it. Tapping the current tab
  returns its screen to the top, so a tab's main scroll view should not bring its own controller.
- `shell_metrics.dart`: `ShellMetrics`, the padding and maximum width of a tab's content.
- `widgets/shell_tab_view.dart`: tabs built on first visit, kept alive, changed along a shared axis.
- `widgets/shell_tab_bar.dart`: the four labels and the travelling dot.
- `widgets/add_button.dart`, `widgets/avatar_button.dart`, `widgets/wordmark.dart`: what sits on the bars.
- `l10n/`: strings, prefix `shell`.
