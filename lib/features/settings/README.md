# features/settings

- `settings_page.dart`: `SettingsPage`, the page pushed from the Library and the sidebar.
- `settings_screen.dart`: `SettingsScreen`, its content. One column on a phone, two when wide.
- `day_start_sheet.dart`: the sheet that sets the hour at which a day starts.
- `app_version.dart`: the version in the About row; a test keeps it equal to `pubspec.yaml`.
- `sections/`: the groups of the screen (general, look and feel, glass, data). The glass group
  leads with the tier being drawn now and why, followed by the four choices.
- `backup/`: export and import. `BackupController` runs the tasks, `BackupFiles` is the system's
  file dialogs behind an interface, `ImportPreview` works out what a merge would change without
  writing, `import_sheet.dart` shows it and asks.
- `deleted/`: the "recently deleted" page, its controller and rows.
- `widgets/`: pieces shared by the sections.
- `l10n/`: the strings, keys prefixed `settings`.

In a build with a cloud service the account comes first; see `features/account`.

There is no sounds row: the app ships no sounds yet, and a switch that changes nothing would be a
dead control.

`test/features/settings/preview_app.dart` shows the screen over sample data in a browser.
