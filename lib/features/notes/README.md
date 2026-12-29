# features/notes

The notes: a part of the Library, a tile on Today, and the page of an open note. How to use it from
elsewhere, and how it behaves: `docs/contracts-notes-screens.md`.

- `open_note.dart`: `openNote`, `createNote`: the ways in.
- `note_menu.dart`, `link_sheet.dart`: what can be done to one note or many.
- `library/`: `NotesSection`, its tiles and rows, the view sheet, the folders.
- `editor/`: `NoteEditorScreen` finds the note, `NotePageView` is the page; `NoteLineField` one line
  of text, `InkArea` one drawing, `NoteToolBar` the glass bar, `NoteFacts` the lines below the title,
  `page_sheet.dart` the choice of paper.
- `today/`: `QuickNoteTile`.
- `logic/`: `NoteEditorController` (blocks, one undo, autosave), `LineTextController` (the text of a
  line), `InkPad` (a drawing being read, growing, trimmed), `PenTools`, `NoteLibraryController`,
  `NoteActions` (changes with their toast), `NoteText`.
- `paper/`: `PaperLook` (colours and type), `SheetPainter` and `WholeLines` (the print, and text that
  keeps to it), `NotePreview`, `NoteImage` (a note as a PNG), `LineMark`.
- `pictures/`: `NotePictures`, small pictures of drawings, made once; `InkThumbnail` shows one.
