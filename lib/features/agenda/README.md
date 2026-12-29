# features/agenda

Appointments. Other days than today are for the timeline.

- `appointment_editor_screen.dart`: `AppointmentEditorScreen`, the full-page form.
- `appointment_actions.dart`: `AppointmentActions`, saving and deleting with the question how far a
  change goes, and the toast that takes back the latest one.
- `appointment_row.dart`: `AppointmentRow`, one appointment of a day.
- `appointment_text.dart`: when an appointment is, in words.
- `l10n/`: the strings, keys prefixed `agenda`.

Reminders are kept on the appointments but have no input yet: nothing in the app can give one.
