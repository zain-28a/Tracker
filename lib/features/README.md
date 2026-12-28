# features

One folder per screen. Each file below already exists with its final name and public signature,
so imports resolve while the screens are being built; the bodies are filled in by the screen work.

- `shell/app_shell.dart`: `AppShell()`.
- `today/today_screen.dart`: `TodayScreen()`.
- `trackers/trackers_screen.dart`: `TrackersScreen()`.
- `trackers/tracker_editor_screen.dart`: `TrackerEditorScreen({String? trackerId})`.
- `entry/entry_sheet.dart`: `showEntrySheet(context, {required String trackerId, DateTime? day})`.
- `entry/add_sheet.dart`: `showAddSheet(context)`.
- `analytics/analytics_screen.dart`: `AnalyticsScreen()`.
- `analytics/tracker_detail_screen.dart`: `TrackerDetailScreen({required String trackerId})`.
- `settings/settings_screen.dart`: `SettingsScreen()`.

A feature keeps its strings in its own `l10n/` folder (see `lib/l10n/README.md`).
