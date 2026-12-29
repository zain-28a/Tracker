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
  with Z, Y, B, I, U, A.
- **Taking up the pen does not scroll**: it writes on whatever is in view.
- **Drawings** are blocks as wide as the sheet (400 units); their heights are multiples of 96, which
  both prints divide. Paper is added as the pen nears the end, and what stays empty is trimmed when
  saving. After 2400 units a new block follows.
- **Pointers**: a stylus draws at any time and switches to the pen. A finger draws only with the pen
  taken up, and scrolls once a stylus was ever seen; a button on the bar decides otherwise. Two
  fingers scroll the note, or zoom the drawing when they pinch.
- **Line to task**: `NoteToolBar`'s last sign makes a task of the selection or the line and links the
  note to it. Links to a task, a tracker and a day stand below the title.

## Ink over the page

`PageInk` (`logic/page_ink.dart`) is one transparent drawing over the whole sheet
(`InkController.over`, `InkCanvas.over`), beside the drawings that are blocks. A pointer that comes
down on such a block draws in it; anywhere else, over text and pictures, it draws over the page.

- **What a stroke stands on.** Each stroke is stored under the id of one line of text, checklist item
  or picture, measured from its top left corner in sheet units:
  `Note.inkOver = {"v":1, "text":1.0, "on":{"<id>":[stroke, ...]}}`. It takes the line under its middle,
  at most 120 units below its top. What is written within 2 s and right beside the last stroke takes the
  same line, so that a word does not part; what the lasso moves together stays together.
- **What happens to it.** Text above grows or shrinks: the ink moves with its line, in the same frame.
  The line is parted by Enter: ink on the part that moves on goes along. It is joined to the one above, or
  deleted: the ink stays where it is and stands on the line above. It is moved (pictures): along. A picture
  is resized: the ink on it grows and shrinks with it.
- **Every screen alike.** A sheet with ink is laid out 400 units wide and scaled as a whole, at most to
  560 pixels, with the text size it had at the first stroke (`text`). Its lines break alike on a phone, a
  laptop and with large text. Notes of nothing but text still spread to 720 pixels on a laptop.
- **Limits.** Words typed into the very line that is marked, before the mark, move away under it: ink
  follows lines, not words. The size of text under ink no longer follows the device's setting. The order of
  strokes that stand on different lines is not kept (highlighters excepted, it shows only where they cross).
  A stroke begun in a drawing block ends at its edge. Two fingers scroll; only drawing blocks zoom.
- `SheetLines` knows the top of every item, measured or estimated. New kinds of items on the sheet go into
  `NoteEditorController._list` and are wrapped in `Measured`.

## Lasso

`InkTool.lasso`; the engine's part is in `contracts-ink.md`. One selection at a time in a note
(`NoteEditorController.chosenInk`). The bar offers copy, cut, delete and colours; Ctrl+C, X, V, Delete and
Escape work too. Copied ink (`InkClipboard`) can be pasted into any note while the app runs.

## Pictures

- `NoteImageSource.current.pick()`: the system's photo picker on Android (`image_picker`, no permission),
  the file dialog in the browser. Tests put another source in its place.
- `ImageIntake.take(bytes)`: at most 1600 pixels on the longest side, JPEG quality 82, never above 4 MB
  (only PNG files come near), 10 at a time. What the camera noted, such as the place, is taken out.
- `AppServices.noteImages` (`NoteImageStore`): one file per picture in the app's folder, an IndexedDB of its
  own in the browser. Not in the app's database, which holds all it has in memory. A write that fails
  throws. Files no note names are removed at the next start.
- Export version 4 has `noteImages: [{id, data}]` (base64) and `inkOver`; versions 1 to 3 are read as they
  are, and an app that knows only version 3 refuses a file of version 4 instead of losing things.

## Selections over several lines

Inside a line the field selects. When a mouse, a handle or a finger after a long press leaves it,
`SpanLayer` takes over: `NoteEditorController.span`, `select`, `selectEverything`, `deleteSpan`, `copySpan`,
`pasteText`. Style buttons act on all of it, typing replaces it. Shift with the arrows goes on into the
next line. `NoteClipboard` keeps the styles of what was copied, for pasting inside the app; other apps get
the words. The edits themselves are in `domain/notes/note_lines.dart`, where lines keep their ids.

## Files made of a note

`SheetLayout.of(note, ...)` lays a note out as the editor does, to a twentieth of a unit (a test holds the two
together: change both). `NoteImage.png` and `NotePdf.build` paint it. The PDF has A4 pages on the note's paper
that end between lines and not through a stroke or picture. Text and ink are a picture of 240 dots to the
inch made by the app's own text engine, so Arabic is as on screen, but the text cannot be searched or copied.
`PdfFile` writes the file; there is no PDF package.

## Speed

- Lists show `NotePictures`: each drawing is painted once, in steps, and stored 800 pixels wide under
  a stamp of its content.
- A heavy drawing (over some 20,000 points) opens with that picture while it is read, and until its
  tiles are made. At most 16,000 points of outlines are worked out in one frame.
- The partial eraser has only the place it rubs drawn again, however long the line.

## Tests and a look

`test/features/notes/`; `preview_app.dart` there runs the app over sample notes (`?lang=ar`,
`&heavy=1`, `&empty=1`).
