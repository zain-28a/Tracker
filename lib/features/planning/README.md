# features/planning

What tasks and appointments share: days, times and repetition, in words and as inputs.

- `planning_text.dart`: `PlanningText` writes days ("Tomorrow"), times, lengths and rules of repetition.
- `month_calendar.dart`: `MonthCalendar`, a month to choose any day from.
- `date_sheet.dart`: `showDateSheet`, a day with an optional time.
- `wheels.dart`: the time and duration wheels of these screens, a thin layer over the shared ones.
- `palette_row.dart`: `PaletteRow`, the data colours to choose from.
- `day_watcher.dart`: `DayWatcher`, the logical day, told anew when it changes.
- `recurrence_sheet.dart`: `showRecurrenceSheet`, how something repeats and when it ends.
- `scope_sheet.dart`: `showScopeSheet`, how far a change of something repeating goes.
- `form_page.dart`: `FormPage`, the frame of the full-page editors: close, save and one or two columns.
