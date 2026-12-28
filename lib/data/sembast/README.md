# data/sembast

- `sembast_repositories.dart`: `SembastRepositories` and its five stores (`trackers`, `entries`,
  `categories`, `timer`, `settings`).
- `sembast_records.dart`: `SembastRecords`, the shared store of records keyed by id: soft delete,
  restore, purge and ordering. A record that no longer decodes is skipped, not fatal.
- `database_opener.dart`: picks `database_opener_io.dart` or `database_opener_web.dart`.

Records are stored as the JSON their `toJson` writes, the same shape as the export.
