# domain/models

Import `models.dart` for all of them.

- `tracker.dart`: `Tracker`, `EntryMode`. `tracker_validation.dart`: `tracker.validate()`.
- `field.dart`: `FieldDefinition`, the nine `FieldType`s, `SelectOption`, `MeasureUnit`.
- `field_value.dart`: `FieldValue`, sealed, one subclass per field type.
- `goal.dart`, `schedule.dart`: `Goal`, `Schedule`.
- `scoring_config.dart`: `ScoringConfig` (an entry's snapshot) and `ConfigRevision` (a tracker's
  history of rules).
- `entry.dart`: `Entry`, the skipped-day marker (`EntryKind.skip`), `validateEntryValues`.
- `auto_fill.dart`: `AutoFillSource` (a tracker's link) and `AutoFilled` (the mark of an entry).
- `category.dart`: `Category`.
- `stored_record.dart`: `StoredRecord`, the id and dates every record has.
- `json.dart`: `JsonReader`, typed reads whose errors name the place of the bad value.
