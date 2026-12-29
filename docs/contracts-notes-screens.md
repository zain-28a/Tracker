# Contracts: the notes on screen

Import paths are relative to `lib/`. Model, storage and search: `contracts-agenda-notes.md`. The
drawing engine: `contracts-ink.md`.

## Ways in: `features/notes/open_note.dart`

```dart
openNote(context, note, {PageOrigin? from})          // from: the tile the page grows out of
createNote(context, {String? folderId, bool draws = false})
NoteEditorScreen.byId(id)                            // for a link; push it with pushPage
placeOnScreen(context)                               // Rect? of a widget, for `from`
```

`pushPage(navigator, builder, from: ...)` (`app/push_page.dart`) works for any page: with an origin it
uses `ExpandingPageRoute`, which moves, scales and clips but never fades, follows the back gesture,
and leaves to the right when the origin is gone. Under reduced motion it is an ordinary push.

`notes_slot.dart` fills `library`, `today`, `create` and the new `draw` ("New drawing").

## Additions below the screens

- `Note.page` (`NotePage(paper: dark | light, template: blank | ruled | grid | dotted)`), saved by
  `saveContent`, absent from the JSON at its default. `InkDocument.background` is not used by notes:
  the sheet draws the print, so that it goes on unbroken under text and ink.
- `AppSettings.notes` (`NoteSettings`): the library's look and the pen's tools as they were left.
- `AppServices.notePictures` (`PictureStore`): files in the cache folder, or a database of its own in
  the browser. Derived, never exported; tests get a memory store.
- Ink: `InkTone.light` shows a drawing on white (stored colours do not change); `InkCanvas(tone:,
  paintsPage:, standIn:, onScrollAround:)`; `InkController.onEdit`; `InkRaster` reads and paints
  drawings in 5 ms steps. A stroke keeps its JSON, so saving again costs little.

## How it behaves

- **Autosave**: 0.6 s after typing, 1.4 s after a stroke, at most 6 s after the first change, never
  under a moving pen; also when the app goes to the background and when the page closes. A note
  without content is not stored, and one that was emptied is deleted when it is closed.
- **One undo** spans text, paper and all drawings of the note, 200 steps, while the page is open.
- **Text**: every paragraph is a field of its own and runs in the direction of its words. Enter
  parts it, Backspace at its start joins it (an invisible first character makes that work with
  keyboards on screen). `- `, `1. `, `# ` and `[] ` at the start of a line begin a list. Ctrl or ⌘
  with Z, Y, B, I, U. A selection cannot span paragraphs.
- **Drawings** are blocks as wide as the sheet (400 units); their heights are multiples of 96, which
  both prints divide. Paper is added as the pen nears the end, and what stays empty is trimmed when
  saving. After 2400 units a new block follows.
- **Pointers**: a stylus draws at any time and switches to the pen. A finger draws only with the pen
  taken up, and scrolls once a stylus was ever seen; a button on the bar decides otherwise. Two
  fingers scroll the note, or zoom the drawing when they pinch.
- **Line to task**: `NoteToolBar`'s last sign makes a task of the selection or the line and links the
  note to it. Links to a task, a tracker and a day stand below the title.

## Speed

- Lists show `NotePictures`: each drawing is painted once, in steps, and stored 800 pixels wide under
  a stamp of its content.
- A heavy drawing (over some 20,000 points) opens with that picture while it is read, and until its
  tiles are made. At most 16,000 points of outlines are worked out in one frame.
- The partial eraser has only the place it rubs drawn again, however long the line.

## Tests and a look

`test/features/notes/`; `preview_app.dart` there runs the app over sample notes (`?lang=ar`,
`&heavy=1`, `&empty=1`).
