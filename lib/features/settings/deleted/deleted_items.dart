import 'dart:async';

import 'package:flutter/foundation.dart' hide Category;

import '../../../app/app_scope.dart';
import '../../../data/services/services.dart';
import '../../../domain/agenda/appointment.dart';
import '../../../domain/models/models.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_folder.dart';
import '../../../domain/reports/week_review.dart';
import '../../../domain/tasks/tasks.dart';

/// One thing in the "recently deleted" list.
sealed class DeletedItem {
  const DeletedItem();

  /// The deleted record.
  StoredRecord get record;

  /// The name to show: the record's own, or that of an entry's tracker.
  String get name;
}

/// A deleted tracker; its entries come back with it.
class DeletedTracker extends DeletedItem {
  /// Wraps [record].
  const DeletedTracker(this.record);

  @override
  final Tracker record;

  @override
  String get name => record.name;
}

/// A deleted category.
class DeletedCategory extends DeletedItem {
  /// Wraps [record].
  const DeletedCategory(this.record);

  @override
  final Category record;

  @override
  String get name => record.name;
}

/// A deleted entry of a [tracker] that is still there.
class DeletedEntry extends DeletedItem {
  /// Wraps [record] of [tracker].
  const DeletedEntry(this.record, this.tracker);

  @override
  final Entry record;

  /// The tracker the entry belongs to.
  final Tracker tracker;

  @override
  String get name => tracker.name;
}

/// A deleted task.
class DeletedTask extends DeletedItem {
  /// Wraps [record].
  const DeletedTask(this.record);

  @override
  final Task record;

  @override
  String get name => record.title;
}

/// A deleted task list; its tasks were kept.
class DeletedTaskList extends DeletedItem {
  /// Wraps [record].
  const DeletedTaskList(this.record);

  @override
  final TaskList record;

  @override
  String get name => record.name;
}

/// A deleted appointment, with every date of a repeating one.
class DeletedAppointment extends DeletedItem {
  /// Wraps [record].
  const DeletedAppointment(this.record);

  @override
  final AppointmentSeries record;

  @override
  String get name => record.details.title;
}

/// A deleted note.
class DeletedNote extends DeletedItem {
  /// Wraps [record].
  const DeletedNote(this.record);

  @override
  final Note record;

  @override
  String get name => record.heading;
}

/// A deleted note folder; its notes were kept.
class DeletedNoteFolder extends DeletedItem {
  /// Wraps [record].
  const DeletedNoteFolder(this.record);

  @override
  final NoteFolder record;

  @override
  String get name => record.name;
}

/// A deleted review of a week.
class DeletedWeekReview extends DeletedItem {
  /// Wraps [record].
  const DeletedWeekReview(this.record);

  @override
  final WeekReview record;

  @override
  String get name => record.reflection.trim().split('\n').first;
}

/// Watches what was deleted lately and restores it.
class DeletedItemsController extends ChangeNotifier {
  /// Starts watching the storage behind [services].
  DeletedItemsController(this.services) {
    final repositories = services.repositories;
    _subscriptions = <StreamSubscription<void>>[
      repositories.trackers.watchDeleted().listen((list) => _update(() => _trackers = list)),
      repositories.categories.watchDeleted().listen((list) => _update(() => _categories = list)),
      repositories.entries.watchDeleted().listen((list) => _update(() => _entries = list)),
      repositories.trackers.watchAll().listen((list) => _update(() => _live = list)),
      _follow(0, repositories.tasks.tasks.watchDeleted(), DeletedTask.new),
      _follow(1, repositories.tasks.lists.watchDeleted(), DeletedTaskList.new),
      _follow(2, repositories.agenda.series.watchDeleted(), DeletedAppointment.new),
      _follow(
        3,
        // A note that was emptied removes itself; there is nothing to bring back.
        repositories.notes.watchDeleted().map(
          (notes) => notes.where((note) => !note.isBlank).toList(),
        ),
        DeletedNote.new,
      ),
      _follow(4, repositories.noteFolders.watchDeleted(), DeletedNoteFolder.new),
      _follow(5, repositories.weekReviews.watchDeleted(), DeletedWeekReview.new),
    ];
  }

  /// The app's services.
  final AppServices services;

  late final List<StreamSubscription<void>> _subscriptions;
  List<Tracker>? _trackers;
  List<Category>? _categories;
  List<Entry>? _entries;
  List<Tracker>? _live;

  /// The deleted tasks, lists, appointments, notes and folders, each kind in
  /// its place; `null` until read.
  final List<List<DeletedItem>?> _planning = List<List<DeletedItem>?>.filled(6, null);

  StreamSubscription<void> _follow<T>(
    int place,
    Stream<List<T>> records,
    DeletedItem Function(T record) wrap,
  ) => records.listen((list) => _update(() => _planning[place] = list.map(wrap).toList()));

  List<DeletedItem> _items = const <DeletedItem>[];
  int _hiddenEntries = 0;

  /// The deleted things, latest first.
  List<DeletedItem> get items => _items;

  /// Deleted entries whose tracker is deleted too. Restoring one would show
  /// nothing, so they wait for their tracker.
  int get hiddenEntries => _hiddenEntries;

  /// Whether everything has been read once.
  bool get isReady =>
      _trackers != null &&
      _categories != null &&
      _entries != null &&
      _live != null &&
      !_planning.contains(null);

  /// Whole days until [item] is removed for good, at least 1.
  int daysLeft(DeletedItem item) {
    final end = item.record.deletedAt!.add(TrackerService.retention);
    final left = end.difference(services.clock.now()).inMinutes / Duration.minutesPerDay;
    return left.ceil().clamp(1, TrackerService.retention.inDays);
  }

  /// Brings [item] back and returns what takes that back again.
  Future<UndoToken> restore(DeletedItem item) async {
    final id = item.record.id;
    switch (item) {
      case DeletedTracker():
        await services.trackerService.restore(id);
        return UndoToken(() => services.trackerService.delete(id));
      case DeletedCategory():
        await services.categoryService.restore(id);
        return UndoToken(() => services.categoryService.delete(id));
      case DeletedEntry(:final record, :final tracker):
        final displaced = await _displacedBy(record, tracker);
        await services.entryService.restore(id);
        return UndoToken(
          // Restoring the entry it replaced puts this one back in the list.
          () => displaced == null
              ? services.entryService.delete(id)
              : services.entryService.restore(displaced),
        );
      case DeletedTask():
        return services.tasks.tasks.restore(<String>[id]);
      case DeletedTaskList():
        await services.tasks.lists.restore(id);
        return UndoToken(() => services.tasks.lists.delete(id));
      case DeletedAppointment():
        await services.appointments.restore(id);
        return UndoToken(() => services.appointments.deleteSeries(id));
      case DeletedNote():
        await services.notes.restore(<String>[id]);
        return UndoToken(() => services.notes.delete(<String>[id]));
      case DeletedNoteFolder():
        await services.noteFolders.restore(id);
        return UndoToken(() => services.noteFolders.delete(id));
      case DeletedWeekReview():
        await services.weekReviews.restore(id);
        return UndoToken(() => services.weekReviews.delete(id));
    }
  }

  /// The entry that gives way when [entry] returns to its day: a tracker with
  /// one entry a day keeps one.
  Future<String?> _displacedBy(Entry entry, Tracker tracker) async {
    if (entry.isSkip || tracker.entryMode != EntryMode.once) return null;
    final sameDay = await services.repositories.entries.inRange(
      entry.day,
      entry.day,
      trackerId: tracker.id,
    );
    return sameDay.where((other) => !other.isSkip).lastOrNull?.id;
  }

  void _update(VoidCallback store) {
    store();
    if (!isReady) return;
    final live = <String, Tracker>{for (final tracker in _live!) tracker.id: tracker};
    final deletedTrackers = <String>{for (final tracker in _trackers!) tracker.id};
    // Removing a skipped mark is not a delete the user would look for here.
    final entries = _entries!.where((entry) => !entry.isSkip);
    _items = <DeletedItem>[
      for (final tracker in _trackers!) DeletedTracker(tracker),
      for (final category in _categories!) DeletedCategory(category),
      for (final entry in entries)
        if (live[entry.trackerId] case final tracker?) DeletedEntry(entry, tracker),
      for (final kind in _planning) ...kind!,
    ]..sort((a, b) => b.record.deletedAt!.compareTo(a.record.deletedAt!));
    _hiddenEntries = entries.where((entry) => deletedTrackers.contains(entry.trackerId)).length;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}
