# data/services

Use cases that stamp dates, take snapshots or span repositories. Get them from
`AppScope.of(context)`.

- `tracker_service.dart`: save, duplicate, archive, delete with undo, reorder, purge.
- `entry_service.dart`: log with a snapshot, edit, delete with undo, skip a day, fill a linked tracker.
- `timer_service.dart`: start, pause, resume, finish into an entry, discard.
- `category_service.dart`: create, rename, delete with undo, reorder.
- `backup_service.dart`: JSON export and import, CSV export.
- `undo_token.dart`: `UndoToken`, what a delete returns.
- `service_context.dart`: the shared dependencies, and `RecordNotFoundException`.
- `service_lanes.dart`: runs overlapping calls one at a time, so a double tap acts once.
- `services.dart`: all of the above in one import.
