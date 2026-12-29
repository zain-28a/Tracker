import 'dart:convert';
import 'dart:typed_data';

import '../agenda/appointment.dart';
import '../models/category.dart';
import '../models/entry.dart';
import '../models/json.dart';
import '../models/stored_record.dart';
import '../models/tracker.dart';
import '../notes/note.dart';
import '../notes/note_folder.dart';
import '../reports/week_review.dart';
import '../tasks/tasks.dart';
import '../timer/timer_state.dart';
import 'export_bundle.dart';

/// Why a file could not be imported. The settings screen maps each one to a
/// message in the user's language.
enum ImportErrorCode {
  /// The text is not JSON at all.
  notJson,

  /// It is JSON, but not a Disciline export.
  notAnExport,

  /// The file was written by a newer version of the app.
  newerVersion,

  /// A record is missing a value or holds one of the wrong kind.
  invalidRecord,

  /// Two records of the same kind share an id.
  duplicateId,
}

/// Thrown by [ExportCodec.decode] when a file cannot be imported. Nothing
/// is written to storage when this is thrown.
class ImportException implements Exception {
  /// Creates the error.
  const ImportException(this.code, this.message, {this.path});

  /// The kind of problem.
  final ImportErrorCode code;

  /// The problem in plain English, for logs and bug reports.
  final String message;

  /// Where in the file the problem is (for example `entries[14].day`), when
  /// it concerns one value.
  final String? path;

  @override
  String toString() => 'ImportException(${code.name}): $message';
}

/// Writes and reads the full JSON export.
///
/// The document is one object:
///
/// ```json
/// { "app": "disciline", "schemaVersion": 4, "exportedAt": "...Z",
///   "trackers": [...], "categories": [...], "entries": [...],
///   "taskLists": [...], "tasks": [...], "taskSessions": [...],
///   "appointments": [...], "appointmentExceptions": [...],
///   "noteFolders": [...], "notes": [...],
///   "weekReviews": [...], "noteImages": [{ "id": "...", "data": "<base64>" }],
///   "timers": [...], "taskTimers": [...], "settings": {...} | null }
/// ```
///
/// Each record is written exactly as it is stored. A file with a higher
/// `schemaVersion` than [schemaVersion] is refused, so an older app never
/// drops what it does not know. Older files are read as they are: version 1
/// had no tasks, appointments or notes; version 2 had one live timer at most, as
/// `timer` or `taskTimer`. Two builds wrote a version 3: the released 1.1.0, with
/// `timers`, `taskTimers` and `weekReviews`, and a trial of the notes, with
/// `noteImages`, ink over text and the timers of version 2. Version 4 has all of
/// it. A list that is absent is empty.
abstract final class ExportCodec {
  /// The version this app writes.
  static const int schemaVersion = 4;

  /// The value of the `app` key, which marks the file as ours.
  static const String appId = 'disciline';

  /// The bundle as a JSON object.
  static JsonMap toJson(ExportBundle bundle) => <String, Object?>{
    'app': appId,
    'schemaVersion': schemaVersion,
    'exportedAt': instantToJson(bundle.exportedAt),
    'categories': <Object?>[for (final c in bundle.categories) c.toJson()],
    'trackers': <Object?>[for (final t in bundle.trackers) t.toJson()],
    'entries': <Object?>[for (final e in bundle.entries) e.toJson()],
    'taskLists': <Object?>[for (final record in bundle.taskLists) record.toJson()],
    'tasks': <Object?>[for (final record in bundle.tasks) record.toJson()],
    'taskSessions': <Object?>[for (final record in bundle.taskSessions) record.toJson()],
    'appointments': <Object?>[for (final record in bundle.appointments) record.toJson()],
    'appointmentExceptions': <Object?>[
      for (final record in bundle.appointmentExceptions) record.toJson(),
    ],
    'noteFolders': <Object?>[for (final record in bundle.noteFolders) record.toJson()],
    'notes': <Object?>[for (final record in bundle.notes) record.toJson()],
    'weekReviews': <Object?>[for (final record in bundle.weekReviews) record.toJson()],
    'timers': <Object?>[for (final timer in bundle.timers) timer.toJson()],
    'taskTimers': <Object?>[for (final timer in bundle.taskTimers) timer.toJson()],
    'noteImages': <Object?>[
      for (final MapEntry(key: id, value: bytes) in bundle.noteImages.entries)
        <String, Object?>{'id': id, 'data': base64Encode(bytes)},
    ],
    'settings': bundle.settings,
  };

  /// The bundle as JSON text, indented so it can be read and diffed.
  static String encode(ExportBundle bundle) =>
      const JsonEncoder.withIndent('  ').convert(toJson(bundle));

  /// Reads [text] back into a bundle, checking every record.
  ///
  /// Throws an [ImportException] that says what is wrong and where.
  static ExportBundle decode(String text) {
    final Object? document;
    try {
      document = jsonDecode(text);
    } on FormatException catch (error) {
      throw ImportException(ImportErrorCode.notJson, 'The file is not JSON: ${error.message}');
    }
    if (document is! Map || document['app'] != appId) {
      throw const ImportException(
        ImportErrorCode.notAnExport,
        'The file is not a Disciline export.',
      );
    }
    final version = document['schemaVersion'];
    if (version is! int || version < 1) {
      throw const ImportException(
        ImportErrorCode.notAnExport,
        'The export has no valid schemaVersion.',
        path: r'$.schemaVersion',
      );
    }
    if (version > schemaVersion) {
      throw ImportException(
        ImportErrorCode.newerVersion,
        'The export uses schema version $version; this app reads up to $schemaVersion.',
        path: r'$.schemaVersion',
      );
    }
    try {
      final json = JsonReader(document);
      final settings = json.optObject('settings') == null ? null : json.entries('settings');
      // The only timer up to version 2.
      final timer = document['timer'];
      final taskTimer = document['taskTimer'];
      return ExportBundle(
        exportedAt: json.instant('exportedAt'),
        categories: _unique(json.list('categories', Category.fromJson), 'categories'),
        trackers: _unique(json.list('trackers', Tracker.fromJson), 'trackers'),
        entries: _unique(json.list('entries', Entry.fromJson), 'entries'),
        taskLists: _unique(json.list('taskLists', TaskList.fromJson), 'taskLists'),
        tasks: _unique(json.list('tasks', Task.fromJson), 'tasks'),
        taskSessions: _unique(json.list('taskSessions', TaskSession.fromJson), 'taskSessions'),
        appointments: _unique(
          json.list('appointments', AppointmentSeries.fromJson),
          'appointments',
        ),
        appointmentExceptions: _unique(
          json.list('appointmentExceptions', AppointmentException.fromJson),
          'appointmentExceptions',
        ),
        noteFolders: _unique(json.list('noteFolders', NoteFolder.fromJson), 'noteFolders'),
        notes: _unique(json.list('notes', Note.fromJson), 'notes'),
        weekReviews: _unique(json.list('weekReviews', WeekReview.fromJson), 'weekReviews'),
        timers: <TimerState>[
          ...json.list('timers', TimerState.fromJson),
          if (timer != null) TimerState.fromJson(timer, r'$.timer'),
        ],
        taskTimers: <TaskTimer>[
          ...json.list('taskTimers', TaskTimer.fromJson),
          if (taskTimer != null) TaskTimer.fromJson(taskTimer, r'$.taskTimer'),
        ],
        noteImages: _images(json),
        settings: settings,
      );
    } on ModelFormatException catch (error) {
      throw ImportException(ImportErrorCode.invalidRecord, error.message, path: error.path);
    }
  }

  static Map<String, Uint8List> _images(JsonReader json) {
    final images = <String, Uint8List>{};
    for (final (id, bytes) in json.objects('noteImages', (image) {
      try {
        return (image.string('id'), base64Decode(image.string('data')));
      } on FormatException {
        throw ModelFormatException('${image.path}.data', 'is not base64');
      }
    })) {
      images[id] = bytes;
    }
    return images;
  }

  static List<T> _unique<T extends StoredRecord>(List<T> records, String key) {
    final seen = <String>{};
    for (var i = 0; i < records.length; i++) {
      if (!seen.add(records[i].id)) {
        throw ImportException(
          ImportErrorCode.duplicateId,
          'Two $key share the id ${records[i].id}.',
          path: '\$.$key[$i].id',
        );
      }
    }
    return records;
  }
}
