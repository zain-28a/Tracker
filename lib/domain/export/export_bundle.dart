import 'dart:typed_data';

import '../agenda/appointment.dart';
import '../models/category.dart';
import '../models/entry.dart';
import '../models/json.dart';
import '../models/tracker.dart';
import '../notes/note.dart';
import '../notes/note_folder.dart';
import '../reports/week_review.dart';
import '../tasks/tasks.dart';
import '../timer/timer_state.dart';

/// Everything the app stores, as one value: what a full export writes and
/// an import reads. Deleted records are included, so an export followed by
/// an import restores the "recently deleted" list too.
class ExportBundle {
  /// Creates a bundle.
  const ExportBundle({
    required this.exportedAt,
    this.trackers = const <Tracker>[],
    this.categories = const <Category>[],
    this.entries = const <Entry>[],
    this.taskLists = const <TaskList>[],
    this.tasks = const <Task>[],
    this.taskSessions = const <TaskSession>[],
    this.appointments = const <AppointmentSeries>[],
    this.appointmentExceptions = const <AppointmentException>[],
    this.noteFolders = const <NoteFolder>[],
    this.notes = const <Note>[],
    this.weekReviews = const <WeekReview>[],
    this.timers = const <TimerState>[],
    this.taskTimers = const <TaskTimer>[],
    this.noteImages = const <String, Uint8List>{},
    this.settings,
  });

  /// When the export was made.
  final DateTime exportedAt;

  /// Every tracker, deleted ones included.
  final List<Tracker> trackers;

  /// Every category, deleted ones included.
  final List<Category> categories;

  /// Every entry, deleted ones included.
  final List<Entry> entries;

  /// Every task list, deleted ones included.
  final List<TaskList> taskLists;

  /// Every task, deleted ones included.
  final List<Task> tasks;

  /// Every task session, deleted ones included.
  final List<TaskSession> taskSessions;

  /// Every appointment series, deleted ones included.
  final List<AppointmentSeries> appointments;

  /// Every changed occurrence of an appointment, deleted ones included.
  final List<AppointmentException> appointmentExceptions;

  /// Every note folder, deleted ones included.
  final List<NoteFolder> noteFolders;

  /// Every note, deleted ones included.
  final List<Note> notes;

  /// Every review of a week, deleted ones included.
  final List<WeekReview> weekReviews;

  /// The pictures in the notes, by their ids.
  final Map<String, Uint8List> noteImages;

  /// The live timers of trackers, running or paused.
  final List<TimerState> timers;

  /// The live timers of tasks, running or paused.
  final List<TaskTimer> taskTimers;

  /// The settings map (`AppSettings.toMap`), if exported.
  final JsonMap? settings;

  @override
  bool operator ==(Object other) =>
      other is ExportBundle &&
      sameInstant(other.exportedAt, exportedAt) &&
      sameItems(other.trackers, trackers) &&
      sameItems(other.categories, categories) &&
      sameItems(other.entries, entries) &&
      sameItems(other.taskLists, taskLists) &&
      sameItems(other.tasks, tasks) &&
      sameItems(other.taskSessions, taskSessions) &&
      sameItems(other.appointments, appointments) &&
      sameItems(other.appointmentExceptions, appointmentExceptions) &&
      sameItems(other.noteFolders, noteFolders) &&
      sameItems(other.notes, notes) &&
      sameItems(other.weekReviews, weekReviews) &&
      sameItems(other.timers, timers) &&
      sameItems(other.taskTimers, taskTimers) &&
      _sameImages(other.noteImages, noteImages) &&
      _sameMap(other.settings, settings);

  @override
  int get hashCode => Object.hash(
    instantHash(exportedAt),
    trackers.length,
    entries.length,
    tasks.length,
    notes.length,
  );

  static bool _sameImages(Map<String, Uint8List> a, Map<String, Uint8List> b) =>
      a.length == b.length &&
      a.entries.every((e) => b.containsKey(e.key) && sameItems(e.value, b[e.key]!));

  static bool _sameMap(JsonMap? a, JsonMap? b) {
    if (a == null || b == null) return a == b;
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || b[e.key] != e.value) return false;
    }
    return true;
  }
}
