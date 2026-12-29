# Disciline: build specification, stage 2

> **Resuming after an interruption (29 December 2026).** Several engineers were cut off in the
> middle of their jobs. If files already exist on the paths you own (committed or not, sources or
> tests), they are your predecessor's work on this same job: run `git status`, read them, keep
> what is good, check it against this spec and finish it. Do not start over and do not delete it
> unread. Commit rules: end messages with the trailer lines given below in the build spec.

Tasks, appointments, notes and the full branching timeline. Everything in `docs/build-spec.md`
still holds (quality bar, languages, left-to-right geometry, visual design, motion, feedback,
architecture, commit rules). `docs/decisions.md` wins over both.

## Shared rules

- Every record: uuid id, `createdAt`, `updatedAt`, `deletedAt`; soft delete, restore, purge after
  30 days, JSON round trip, ready for sync. Pure Dart in `lib/domain`, sembast in `lib/data`.
- Logical days (05:00 boundary) and `kWeekStart` (Sunday) apply here too.

## Recurrence (`lib/domain/recurrence/recurrence.dart`, shared by tasks and appointments)

`Recurrence` is an immutable value: every N days, weeks (with chosen weekdays), months (by day of
month, clamped to the month's last day) or years; ending never, on a date, or after a count.
API other modules may rely on:
`const Recurrence({required RecurrenceUnit unit, int interval, Set<int> weekdays, LogicalDate? until, int? count})`,
`Iterable<LogicalDate> occurrences(LogicalDate start, {required LogicalDate from, required LogicalDate to})`,
`LogicalDate? next(LogicalDate start, LogicalDate after)`, `toJson()`, `Recurrence.fromJson`.

## Tasks

- Fields: title, note, list (user-defined, coloured, reorderable), tags, priority (none, low,
  medium, high), **work date** (when I will work on it, optional time) and **deadline** (when it
  must be done, optional time), estimate, subtasks (ordered, checkable), recurrence, optional link
  to a tracker, completion time and an optional quality rating (1 to 5) on completion.
- **Plan for today**: a task is in today's plan when the user puts it there. Nothing is carried
  over silently: an unfinished planned task from an earlier day is asked about (today, postpone,
  delete). Each postponement is recorded (from, to, when), and the count is shown.
- **Estimate against actual**: a timer can run on a task; its sessions add up to actual time, and
  when the task is linked to a tracker each session also logs an entry there. From finished tasks
  with both numbers, a plain estimate-accuracy ratio is available (median of actual / estimate).
- Completing a recurring task creates the next occurrence. Subtasks reset in the new one.
- Bulk actions: complete, move, tag, postpone, delete, all undoable as one step.
- Task adherence of a day = finished / planned for that day; no planned tasks means no value.

## Quick add

One field that understands Arabic (including common Syrian and Gulf spoken forms) and English, on
the device, no network: «بكرا 5 المسا مراجعة فيزياء #جامعة», "gym tomorrow 6pm for 1h !high". It
finds date, time, duration, deadline ("before Thursday", «قبل الخميس»), recurrence, #tag and
priority, returns each with its character range so the field can highlight it live, and leaves the
remaining words as the title. A token the user dismisses stays in the title. Never guess silently:
ambiguous numbers stay as text.

## Appointments

Title, start and end or all-day, place, note, colour, recurrence, reminders (minutes before).
Editing a repeating one asks: this one, this and following, all. Stored as a series plus
exceptions.

## Notes

- A note is a title and ordered blocks: rich text (bold, italic, underline, highlight, heading,
  bullet and numbered lists), checklist, image, and **ink** (a drawing area for pen or finger).
  Folders, tags, pin, colour, archive, search over text, optional link to a task, tracker or day.
  No PDF, no audio.
- **Ink**: pressure and tilt when the device reports them, palm rejection once a stylus is seen,
  pen, highlighter and eraser (whole stroke and partial), a few widths, a small palette, undo and
  redo, plain, ruled, grid and dotted backgrounds, zoom and pan. Smooth at 120 Hz: the live stroke
  is its own layer, finished strokes are cached pictures. Strokes are stored as points, compactly.

## Timeline

The app's signature. The logic was approved in `prototypes/timeline.html`; its look was not: the
owner asked for a better design guided by the research report (its timeline part and
specification). Time runs left to right.

- **Main line**: what happened (left of now) is a bright, solid, lit thread with coloured
  sections for logged time ranges of trackers that have "show on timeline" on; what is planned
  (right of now) is a thinner, quieter thread. "Now" is a white bead of light.
- **Branches**: a task that was postponed leaves the thread where it was first planned. If it has
  a new date it rejoins there; if it is overdue the branch runs on beside "now", open-ended. Each
  postponement pushes the branch one lane further out. Curves are smooth and leave and rejoin the
  thread tangentially.
- **Lanes**: branches, labels and appointments sit in lanes chosen by a layout pass, so no text is
  ever crossed by a line or by other text. This was the prototype's main fault. When there is no
  room, a label is dropped, never overlapped; a selected item always gets its label.
- **Deadlines** are fixed marks on the thread. Selecting a task draws a thread from it to its
  deadline with the time left.
- **Zoom** from hours to years around the pinch point, interpolated in log space, with bands of
  detail (hours, day, week, month, year), hysteresis at the edges, and cross-fades driven by the
  fingers. Zoomed out, items gather into counted clusters, zoomed in they part. Pan has momentum
  and rubber-bands; a small pill returns to now when now is off screen.
- Tapping selects and opens a compact glass card: details, deadline, postponement count, and
  actions (start timer, postpone, bring back to the thread, done). Dragging a task along the
  thread reschedules it, with snap ticks.
- Ctrl/⌘ + wheel zooms and arrow keys move on the laptop. A list alternative serves screen
  readers. Reduced motion replaces camera moves with cross-fades.
