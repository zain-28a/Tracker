# data/agenda

Storage and use cases of appointments. The model is in `lib/domain/agenda`.

- `agenda_repository.dart`: `AgendaRepository`, the interface.
- `sembast_agenda_repository.dart`: `SembastAgendaRepository`, in the stores `appointments` and
  `appointmentExceptions` of the app's database.
- `appointment_service.dart`: `AppointmentService`, what screens use: watch occurrences, create,
  edit and delete with a scope, undo, restore, reminders.
- `serial_queue.dart`: `SerialQueue`, one write at a time. The note service uses it too.
