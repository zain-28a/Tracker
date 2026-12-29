# features

One folder per screen. These are the entry points; each folder's README lists its other files.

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
