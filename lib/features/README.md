# features

One folder per screen. These are the entry points; each folder's README lists its other files.

- `shell/app_shell.dart`: `AppShell()`.
- `today/today_screen.dart`: `TodayScreen()`.
- `library/library_screen.dart`: `LibraryScreen({required LibraryState state})`, the trackers, the tasks
  and the notes.
- `tasks/tasks_screen.dart`: `TasksScreen()`.
- `tasks/editor/task_editor_screen.dart`: `TaskEditorScreen({String? taskId, Task? draft, String? listId})`.
- `notes/open_note.dart`: `openNote`, `createNote`; the notes, see `docs/contracts-notes-screens.md`.
- `agenda/appointment_editor_screen.dart`:
  `AppointmentEditorScreen({AppointmentOccurrence? occurrence, AppointmentDraft? draft})`.
- `trackers/trackers_screen.dart`: `TrackersScreen()`.
- `trackers/tracker_editor_screen.dart`: `TrackerEditorScreen({String? trackerId})`.
- `entry/entry_sheet.dart`: `showEntrySheet(context, {required String trackerId, DateTime? day})`.
- `entry/add_sheet.dart`: `showAddSheet(context)`.
- `timeline/timeline_screen.dart`: `TimelineScreen()`.
- `analytics/analytics_screen.dart`: `AnalyticsScreen()`.
- `analytics/tracker_detail_screen.dart`: `TrackerDetailScreen({required String trackerId})`.
- `settings/settings_page.dart`: `SettingsPage()`, the settings as a pushed page.
- `health/`: sleep and heart rate from Health Connect, under Analytics.
- `screen_time/`: time in apps and its daily limit (Android).
- `auto_fill/`: trackers that fill themselves from screen time or from the watch's sleep.
- `account/`: the account and its sync, in a build that has a cloud service.
- `insights/`: the tiles under Analytics and their pages.
- `reports/`: the reports archive, a report, and the weekly review with its offer on Today.
- `slots/`: where the timeline and the notes plug in.
- `reminders/`: the notifications of tasks and appointments.
- `planning/`, `quick_add/`: what tasks and appointments share, and writing them in one line.

A feature keeps its strings in its own `l10n/` folder (see `lib/l10n/README.md`).
