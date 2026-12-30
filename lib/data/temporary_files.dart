import 'temporary_files_io.dart'
    if (dart.library.js_interop) 'temporary_files_web.dart'
    as platform;

/// Deletes the copies that the system's pickers leave in the app's cache: pictures
/// as they were, with the place they were taken at, and imported backups.
///
/// To be called when the app starts, before anything can be picked. Never throws.
Future<void> deletePickedFiles() => platform.deletePickedFiles();
