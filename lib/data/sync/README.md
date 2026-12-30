# data/sync

Sync between devices, whatever the service. The rule and its reasons are in `docs/sync-design.md`.

- `change_log.dart`: `ChangeLog` notes every change to a record in the transaction that makes it.
- `sync_records.dart`: `SyncRecords` takes changes in and tells what is to be sent.
- `sync_settling.dart`: `SyncSettling`, what versions alone cannot settle: timers, days, repeating tasks.
- `sync_engine.dart`: `SyncEngine` pulls, settles, sends, and carries the pictures of notes.
- `remote_store.dart`: `RemoteStore`, what a service has to offer.
