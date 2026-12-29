# features/reminders

Local notifications for tasks and appointments. Nothing leaves the device.

- `reminder_row.dart`: `ReminderRow`, the row in both editors, and `showReminderSheet`. It asks for the
  permission when the first reminder is chosen.
- `reminder_scheduler.dart`: `ReminderScheduler` keeps what waits on the device in step with the data. Nothing
  else schedules: save a task or an appointment and it follows.
- `reminder_opener.dart`: opens what a tapped reminder is about.
- `reminder_text.dart`: the wording, on the screen and in the notifications.
- `reminder_gateway.dart`: `ReminderGateway`, what is needed of the device, and `NoReminders` for the
  web and tests. `local_reminder_gateway.dart` is the real one.
- `l10n/`: strings, prefix `reminders`.

The domain part (minutes before, the moment they come to) is in `domain/reminders`. On Android,
`TimeZoneReceiver.kt` keeps reminders at their time on the wall when the device changes its time zone.
