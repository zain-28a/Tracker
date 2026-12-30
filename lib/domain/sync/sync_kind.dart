import '../agenda/appointment.dart';
import '../models/category.dart';
import '../models/entry.dart';
import '../models/tracker.dart';
import '../notes/note.dart';
import '../notes/note_folder.dart';
import '../reports/week_review.dart';
import '../tasks/tasks.dart';
import '../timer/timer_state.dart';
import 'shared_settings.dart';

/// The kinds of records that sync, each kept in the local store [store], which
/// is also its name in the account.
///
/// They are sent in the order declared here. It matters: an owner comes before
/// what belongs to it, and a finished session before the timer it came from.
/// Renaming a store or changing the shape of a record in a way that older
/// versions cannot read asks for a new `ExportCodec.schemaVersion`.
enum SyncKind {
  /// The settings all devices share.
  sharedSettings('sharedSettings', SharedSettings.fromJson),

  /// Categories of trackers.
  category('categories', Category.fromJson),

  /// Lists of tasks.
  taskList('taskLists', TaskList.fromJson),

  /// Folders of notes.
  noteFolder('noteFolders', NoteFolder.fromJson),

  /// Trackers.
  tracker('trackers', Tracker.fromJson),

  /// Tasks.
  task('tasks', Task.fromJson),

  /// Appointments.
  appointment('appointments', AppointmentSeries.fromJson),

  /// Notes, without the bytes of their pictures.
  note('notes', Note.fromJson),

  /// Reviews of weeks.
  weekReview('weekReviews', WeekReview.fromJson),

  /// Entries and marks of skipped days.
  entry('entries', Entry.fromJson, owner: tracker, ownerKey: 'trackerId'),

  /// Finished sessions of tasks.
  taskSession('taskSessions', TaskSession.fromJson, owner: task, ownerKey: 'taskId'),

  /// Changed or cancelled occurrences of appointments.
  appointmentException(
    'appointmentExceptions',
    AppointmentException.fromJson,
    owner: appointment,
    ownerKey: 'seriesId',
  ),

  /// Live timers of trackers, one for each tracker.
  timer('timer', TimerState.fromJson, idKey: 'trackerId'),

  /// Live timers of tasks, one for each task.
  taskTimer('taskTimer', TaskTimer.fromJson, idKey: 'taskId');

  const SyncKind(this.store, this.decode, {this.owner, this.ownerKey, this.idKey = 'id'});

  /// The name of the local store, and of the kind in the account.
  final String store;

  /// Builds the model, or throws a [FormatException].
  final Object Function(Object? json, [String path]) decode;

  /// What a record of this kind belongs to. It is cleared out with it.
  final SyncKind? owner;

  /// Where a record names its owner.
  final String? ownerKey;

  /// Where a record holds the key it is stored under.
  final String idKey;

  /// Whether these are live timers.
  bool get isTimer => this == timer || this == taskTimer;

  /// The kind called [store], or `null` for one this version does not know.
  static SyncKind? named(String store) {
    for (final kind in values) {
      if (kind.store == store) return kind;
    }
    return null;
  }
}
