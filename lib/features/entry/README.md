# features/entry

Logging entries, the quick-add sheet and the live timer. The public functions and `TimerController`
are described in `docs/contracts.md`, section 9.

- `entry_sheet.dart`: `showEntrySheet`, log or edit the entries of one tracker and day.
- `entry_form.dart`: the sheet's state: day, entries, what is being edited, save, delete, skip.
- `entry_inputs.dart`: the values being filled in, with their pads and text controllers.
- `time_range_draft.dart`: turns two times of day into instants on a logical day.
- `entry_body.dart`: the scrolling body and the pinned footer.
- `entry_total.dart`: the day's rolling total, its goal and progress; `RollingDuration`.
- `day_picker.dart`: the day stepper and the calendar, past days and today only.
- `entry_list.dart`: the day's entries, and deleting with undo.
- `entry_text.dart`: writes days, times, values and goals in both languages.
- `fields/`: one input per field type; `field_section.dart` picks the right one.
- `add_sheet.dart` opens with the line of `features/quick_add/`.
- `add_sheet.dart`, `add_targets.dart`, `add_choices.dart`: the quick-add sheet, its coloured
  targets, and which trackers it offers in what order.
- `sheet_flow.dart`: keeps all of these in one sheet.
- `timer/`: `timer_controller.dart` (state for any screen), `timer_flow.dart` (start, finish and
  discard, with the questions they may ask), `timer_sheet.dart` (the full view), `hold_button.dart`,
  `breathing_glow.dart`, `timer_question.dart` (the parts of those questions). Tasks have their own flow
  in `features/tasks/timer/`; timers of both kinds run side by side.
- `l10n/`: the strings.
