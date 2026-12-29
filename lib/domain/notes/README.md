# domain/notes

Notes: a title, a body of blocks, and how they are filed and found. Pure Dart. The public API with
examples is in `docs/contracts-agenda-notes.md`.

- `styled_text.dart`: `StyledText`, text plus marks (bold, italic, underline, highlight) and every
  edit on it. Marks are kept in one normal form, so equal looks are equal values.
- `note_block.dart`: `NoteBlock`, sealed: `TextBlock`, `ChecklistBlock`, `ImageBlock`, `InkBlock`.
- `note_document.dart`: `NoteDocument`, the ordered blocks.
- `document_editing.dart`: what Enter, Backspace and the style buttons do, with the caret.
- `note_lines.dart`: `NoteLines`, the same blocks as lines, for edits over several of them.
- `note.dart`: `Note`, the stored record; `NoteLink`; `NoteTags`.
- `note_page.dart`: `NotePage`, the paper (dark or light) and what is printed on it.
- `note_folder.dart`: `NoteFolder`.
- `note_filter.dart`: `NoteFilter` (folder, tag, link, archive) and `TagCount`.
- `text_folding.dart`: `TextFolding`, what makes search blind to vowel marks, hamzas and case.
- `note_search.dart`: `NoteSearch`, with ranking, highlights and snippets.
