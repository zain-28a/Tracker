# Contracts: navigation, tasks and appointments on screen

Import paths are relative to `lib/`.

## Plugging in the timeline and the notes: `features/slots/`

One file per feature, so both can be filled at the same time. Nothing else has to change.

```dart
// timeline_slot.dart
const TimelineSlot timelineSlot = TimelineSlot(tab: _buildTimeline);

// notes_slot.dart
const NotesSlot notesSlot = NotesSlot(
  library: _buildNotes,        // the Notes part of the Library
  today: _buildQuickNote,      // the last section of Today: one tile
  create: _createNote,         // "New note" in the add sheet; gets the shell's context
  linked: _buildLinkedNotes,   // the notes linked to a task or tracker, on its page
);
```

- The functions are top level, so the slot stays `const`. A part left out is not shown.
- A tab or a part of the Library fills its frame on black, in one vertical scroll view without a
  controller of its own (it takes the `PrimaryScrollController`), padded with
  `ShellMetrics.scrollPadding(context, width)`. That accounts for the bars and for the sidebar.
- The first child of a part of the Library is `const LibraryTitle(LibrarySection.notes)`: a
  title where the part stands alone, nothing under the slab that names the parts.
- Beside the sidebar `MediaQuery.sizeOf(context)` is the room of the screen, not of the window.
- Sideways gestures only on a clear target such as a row: a swipe elsewhere changes the tab.

## Navigation

```dart
pushPage<T>(NavigatorState navigator, WidgetBuilder builder)     // app/push_page.dart: every full page
openSettings(context)                                            // features/library/library_title.dart
ShellScope.maybeOf(context)?.openLibrary(LibrarySection.tasks)   // from a screen inside the shell
ShellPlace(name: ShellTab.timeline, onBack: ..., onReselect: ..., child: ...)
enum ShellTab { today, timeline, analytics, library }            // .icon, .selectedIcon, .label(l10n)
```

A place inside the shell never uses a `PopScope` of its own: all places live on one page, so it would
answer for the others too. `ShellPlace` (`features/shell/shell_scope.dart`) says what Back does while the
place is open (`null`: nothing to close) and what a tap on its own tab does (`null`: back to the top).

## Tasks: `features/tasks/`

```dart
TaskEditorScreen({String? taskId, Task? draft, String? listId})
TaskRow(task:, color:, onToggle:, onOpen:, ...)   TaskGroup(header:, count:, rows:)
final actions = TaskActions(context);             // complete, reopen, planFor, unplan, delete, ...
showTaskMenu(actions, tasks, onEdit: ...)         // everything, for one task or many
deleteTasks(actions, tasks)                       // asks when one repeats
showTriageSheet(actions)                          // what to do with tasks left over
startTaskTimer(context, taskId: id)               // at once, beside any other timer
finishTaskTimer(context, id)  discardTaskTimer(context, id)  showTaskTimerSheet(context, id)
LiveTimers(repositories)                          // ValueListenable<List<LiveTimer>>, trackers and tasks
```

`TaskActions` shows the undo toast itself. Give it the context of a screen, not of a sheet.

## Appointments: `features/agenda/`

```dart
AppointmentEditorScreen({AppointmentOccurrence? occurrence, AppointmentDraft? draft})
AppointmentActions(context).create(details, recurrence:) / .edit(occurrence, details, rule:) / .delete(occurrence)
AppointmentRow(occurrence:, onOpen:, onDelete:)
```

The actions ask how far a change goes, spell out the weekdays of a weekly rule, and let only the
latest change be undone. Undoing removes the records a change had made, so the second half of a split
series does not turn up among the deleted things.

## Shared: `features/planning/`

`PlanningText.of(context)` (days by name, times, rules), `showDateSheet`, `showRecurrenceSheet`,
`showScopeSheet`, `MonthCalendar`, `PaletteRow`, `FormPage`, `DayWatcher`. All wheels are in
`wheels.dart`, also those of entries and goals (`DurationWheels(minuteStep: 1)`).

## Reminders: `features/reminders/`

A task and an appointment carry `reminders`, minutes before (`Task.reminders` counts back from the work
date, or from the deadline without one; 09:00 where there is no time). Save them and the notifications
follow: `ReminderScheduler` listens to the data, and nothing else schedules.

```dart
ReminderRow(reminders:, when:, wholeDay:, onChanged:)       // a row of a form; asks for permission by itself
AppScope.of(context).reminders.isSupported                  // false on the web: leave the row out
```
