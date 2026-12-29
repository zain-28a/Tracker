# data/notes

Storage and use cases of notes and their folders. The model is in `lib/domain/notes`.

- `note_repository.dart`: `NoteRepository` and `NoteFolderRepository`, the interfaces.
- `sembast_note_repositories.dart`: both on sembast, in the stores `notes` and `noteFolders`.
- `note_service.dart`: `NoteService`: drafts, autosave, pin, archive, file, tag, link, delete.
- `note_folder_service.dart`: `NoteFolderService`.
- `picture_store.dart`: `PictureStore`, pictures of drawings kept between visits, outside the
  database: files in the cache folder (`_io`) or a database of its own in the browser (`_web`).
- `note_image_store.dart`: `NoteImageStore`, the pictures the user put into notes: files in the app's
  folder (`_io`) or an IndexedDB of its own (`_web`). `jpeg.dart` takes out what a camera noted.

A drawing is stored inside its note. Pictures are not: a block holds only the key of one.
