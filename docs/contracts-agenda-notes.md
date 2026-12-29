# Contracts: appointments and notes

Domain in `lib/domain/agenda` and `lib/domain/notes`, storage and services in `lib/data/agenda` and
`lib/data/notes`. As everywhere: read streams, write through the services, create a stream once and
never inside `build`. No strings here are meant for the user; issues are enums to be translated.

## Wiring

Nothing is wired yet. In `bootstrap()`, with `repositories` a `SembastRepositories`:

```dart
final appointments = AppointmentService(
  repository: SembastAgendaRepository(repositories.database),
  clock: clock, ids: ids, currentLogicalDay: () => settings.value.logicalDay);
final notes = NoteService(
  repository: SembastNoteRepository(repositories.database), clock: clock, ids: ids);
final noteFolders = NoteFolderService(
  repository: SembastNoteFolderRepository(repositories.database), clock: clock, ids: ids);
```

- Carry the three services in `AppServices`.
- Add their `purgeDeletedBefore(cutoff)` to the 30-day purge at start.
- Export and import: every record has `toJson` and `fromJson(value, path)`, and every repository
  offers `all(includeDeleted: true)` and `saveAll`. The records are `AppointmentSeries`,
  `AppointmentException`, `Note` and `NoteFolder`.
- Stores used: `appointments`, `appointmentExceptions`, `notes`, `noteFolders`.

## Appointments

### Model

```dart
WallDateTime.at(date, 9, 30)      WallDateTime.of(instant)      .toInstant()   .addDays(n)
sealed AppointmentTime            // firstDate, lastDate, isAllDay, spanDays, isValid
  TimedSpan(start, end)           TimedSpan.lasting(start, minutes)
  AllDaySpan(first, last)         AllDaySpan.on(date)           // both ends included
AppointmentDetails({title, time, color, place = '', note = '', reminders /* minutes before */})
  .validate()                     // Set<AppointmentIssue>, empty = fine
  .copyWith(...)
```

- Times are **wall-clock times without a zone**: 09:00 stays 09:00 across a clock change, and in
  another country it is 09:00 there. A time that a clock change skips moves on by the gap.
- `WallDateTime.date` is the date on the clock; 02:00 on the 13th shows under logical day 12.
- A whole-day appointment covers logical days (05:00 to 05:00).

### Reading

```dart
service.watchDays(first, last);           // Stream<List<AppointmentOccurrence>>, logical days
service.watchAgenda();                    // Stream<Agenda>, to ask many ranges of one value
agenda.between(from, to);                 // instants, `to` exclusive
agenda.onDays(first, last);  agenda.onDay(date);
agenda.occurrence(seriesId, date);        // from an occurrence's key; null when gone
```

`AppointmentOccurrence`: `details` (what to show), `start`, `end` (exclusive), `isAllDay`,
`repeats`, `key` (stable, for widgets), `date` (the date the rule gave it, which **names** it even
after it was moved), `firstDay(logicalDay)`, `lastDay(logicalDay)`. Lists come in calendar order.
The timeline should hold one `Agenda` and call `between` for the visible range.

### Writing

```dart
await service.create(details, recurrence: rule);
final undo = await service.edit(occurrence, occurrence.details.copyWith(title: 'x'),
    scope: EditScope.thisOne /* thisAndFollowing, all */);
final undo = await service.delete(occurrence, scope: EditScope.all);
await service.restore(seriesId);          // from watchDeleted()
```

- `SeriesEditor.scopesFor(occurrence.series, recurrenceChanged: ...)` lists the choices to offer.
  Ask only when there is more than one. For an appointment that does not repeat it is `[all]`.
- Pass `recurrence:` only if the editor lets the user change it, starting from
  `occurrence.series.recurrence`; `null` stops repeating and leaves the edited occurrence. A new
  rule with `thisOne` throws `ArgumentError`.
- `AppointmentValidationException(issues)`: `missingTitle`, `endsBeforeStart`, `invalidReminder`,
  `neverHappens` (the rule ends before it begins, or leaves only cancelled occurrences).
- `RecordNotFoundException`: the occurrence was removed or cancelled meanwhile.

What an edit does:

1. The edited occurrence ends up exactly as the user left it.
2. Only changed values spread. A value changed for several occurrences replaces what single ones
   had set for themselves; untouched values keep their exceptions. Cancelled ones stay cancelled.
3. Moving to another date with a wider scope moves the pattern: daily rules shift, weekly ones move
   that weekday and leave the others (one dropped on another chosen weekday merges with it),
   monthly and yearly ones take the new day of the month.
4. "This and following" splits the series; the later half has a new series id, unless every
   earlier occurrence was cancelled: then the series goes on under its own id. A count is that of
   the whole series and is shared out between the halves. When the series had no count and one is
   set, it counts from the edited occurrence.
5. A series left without any occurrence is deleted.

### Reminders

```dart
final due = await service.remindersBetween(from, to);   // List<DueReminder>, in order
due.first.at;  due.first.key;  due.first.occurrence;  due.first.minutesBefore;
```

`key` is stable, so a scheduler can compare what is scheduled with what should be. Plan again after
each agenda change, when the zone changes, and when the planned range runs out. Whole days count on the calendar, the
rest on the clock. Reminders of whole-day appointments count back from 09:00 on the first day
(`Agenda.allDayReminderMinute`): 0 is that morning, 1440 the morning before.

## Notes

### Model

```dart
Note: title, document, folderId?, tags, links, color?, isPinned, archivedAt?, editedAt
  .heading      // the title, else the first line; '' when there are no words
NoteDocument(blocks): withBlock, inserting, moving, without, block(id), numberOf(id), plainText
sealed NoteBlock(id):
  TextBlock(id, style: TextBlockStyle.paragraph /* heading, bullet, numbered */, text: styled)
  ChecklistBlock(id, items): toggled(itemId), withItem, inserting, without, moving, doneCount
  ImageBlock(id, imageId:, width:, height:, caption:)      // the picture is stored elsewhere
  InkBlock(id, drawing)                                     // InkDocument.toJson(), kept as is
NoteLink.task(id)  NoteLink.tracker(id)  NoteLink.day(date)
```

- Each list item is its own `TextBlock`; numbers come from `document.numberOf(id)`.
- Leave `InkBlock.drawing` as `{}` until the first stroke, so that an untouched note stays blank.
- A folder, task or tracker may have been deleted: show only what still exists.

### Rich text: `StyledText`

Immutable text plus marks (`bold`, `italic`, `underline`, `highlight`), offsets in UTF-16 units like
`TextSelection`.

```dart
styled.edited(newText, caret: selection.baseOffset, marks: chosenStyle);   // after a TextField change
styled.toggle(TextMarkType.bold, start, end);   styled.covers(type, start, end);
styled.marksForTyping(offset);                  // what the style buttons show at the caret
styled.runs;                                    // List<StyledRun(text, marks)>, one TextSpan each
styled.insert / insertStyled / delete / replace / slice / split / followedBy
```

Typing continues the marks of the character before it. Pass `marks:` when the user pressed a style
button with nothing selected.

### Keyboard edits (`document_editing.dart`)

```dart
document.splitAt(NoteCaret(blockId, offset, itemId: ...), ids.newId);        // Enter
document.mergeBackward(NoteCaret(blockId, 0, itemId: ...), ids.newId);       // Backspace at start
document.withStyle(blockId, style, ids.newId);   document.withChecklist(blockId, ids.newId);
```

The first two return `DocumentEdit(document, caret)`, or `null` when there is nothing to do (below
an image or drawing: select that block).

### Service

```dart
final draft = notes.draft(folderId: id);        // not stored until something is in it
final saved = await notes.saveContent(note);    // autosave: title and body only
await notes.save(note);                         // everything
notes.watch(const NoteFilter(folderId: id));    // also tag:, link:, archived:
notes.watch(NoteFilter.unfiled(folderIds));     // in no existing folder
notes.watchTags();                              // List<TagCount(tag, count)>
```

`setPinned`, `setArchived`, `moveToFolder`, `setColor`, `changeTags(add:, remove:)`, `changeLinks`
and `delete` take several ids and return one `UndoToken` that takes back only that change. Lists are
pinned first, then by `editedAt`, which only content moves. `saveContent` throws
`RecordNotFoundException` when the note was deleted meanwhile.

`NoteFolderService`: `watchAll`, `create`, `rename`, `reorder`, `delete` (notes stay), `restore`.

Whoever stores pictures: at start, remove those whose key is not in `await notes.usedImageIds()`.

### Search

```dart
final search = NoteSearch();                    // keep it while the field is open
final hits = search.search(allNotes, query);    // List<NoteSearchHit>, best first
hit.title.text; hit.title.ranges;               // (start, end) pairs to highlight
hit.snippet;                                    // one line; cutBefore and cutAfter ask for an ellipsis
```

Every word must occur; `#word` looks at tags only. Vowel marks, tatweel, hamza forms, ة/ه, ى/ي,
Arabic digits and letter case make no difference. `TextFolding.fold(text)` gives the same treatment
to any other search (tasks, trackers).
