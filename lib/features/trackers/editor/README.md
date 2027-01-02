# features/trackers/editor

The form behind `TrackerEditorScreen`. Nothing is stored before the user saves.

- `editor_page.dart`: `EditorPage`, the page: top bar, examples, sections, saving, leaving.
- `editor_controller.dart`: `EditorController`, the state and every edit.
- `editor_draft.dart`: `EditorDraft`, `GoalDraft`, `ScheduleDraft`: the unfinished tracker.
- `editor_issues.dart`: `EditorIssues`, what keeps a draft from being saved, per place.
- `editor_text.dart`: `EditorText`, values and previews in words, in both languages.
- `editor_templates.dart`: `EditorTemplate`, the optional examples.
- `identity/`: name, icon, palette, colour mixer (`ReadableColor` keeps it readable on black).
- `fields/`: the field list, the nine types, the settings of a field, the choices of a select.
- `goal/`: main field, goal type, values, preview.
- `schedule/`: schedule types, weekdays, interval and its first day.
- `details/`: filling by itself, entries per day, category, timeline.
- `widgets/`: `Reveal`, `ReorderRows`, `SelectMark`, `EditorSection` and its small parts.
- `l10n/`: the strings, keys starting with `editor`.
