# data/notes

Storage and use cases of notes and their folders. The model is in `lib/domain/notes`.

- `note_repository.dart`: `NoteRepository` and `NoteFolderRepository`, the interfaces.
- `sembast_note_repositories.dart`: both on sembast, in the stores `notes` and `noteFolders`.
- `note_service.dart`: `NoteService`: drafts, autosave, pin, archive, file, tag, link, delete.
- `note_folder_service.dart`: `NoteFolderService`.

A drawing is stored inside its note. Pictures are not: a block holds only the key of one.
