import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../data/services/services.dart';
import '../../domain/models/models.dart';
import '../../domain/scoring/scoring.dart';
import 'entry_inputs.dart';

/// The state of the entry sheet: the chosen day with its entries, the values
/// being filled in and whether they edit a stored entry.
///
/// In a "many" tracker the form adds a new entry unless a row was tapped. In
/// a "once a day" tracker it always edits the day's single entry.
class EntryForm extends ChangeNotifier {
  EntryForm._(
    this._services,
    this._tracker,
    this._day,
    this._entries,
    this._timer,
    Entry? editing,
  ) {
    _load(editing ?? _single);
    _follow();
    _subscriptions
      ..add(
        _services.repositories.trackers.watch(_tracker.id).listen((next) {
          if (next == null || next == _tracker) return;
          _tracker = next;
          notifyListeners();
        }),
      )
      ..add(
        _services.repositories.timers.watchAll().listen((all) {
          final next = all.where((timer) => timer.trackerId == _tracker.id).firstOrNull;
          if (next == _timer) return;
          _timer = next;
          notifyListeners();
        }),
      );
  }

  /// Reads what the sheet needs, so that it opens at its final height.
  /// `null` when the tracker does not exist. [day] past today becomes today.
  /// The entry [entryId], when it is there, is edited, on its own day.
  static Future<EntryForm?> open(
    AppServices services, {
    required String trackerId,
    LogicalDate? day,
    String? entryId,
  }) async {
    final tracker = await services.repositories.trackers.get(trackerId);
    if (tracker == null || tracker.isDeleted) return null;
    final today = services.today;
    final asked = entryId == null ? null : await services.repositories.entries.get(entryId);
    final wanted = asked != null && asked.trackerId == trackerId && !asked.isDeleted
        ? asked.day
        : day;
    final chosen = wanted == null || wanted.isAfter(today) ? today : wanted;
    final entries = await services.repositories.entries.inRange(
      chosen,
      chosen,
      trackerId: trackerId,
    );
    final timer = await services.repositories.timers.of(trackerId);
    final editing = entries.where((entry) => entry.id == entryId && !entry.isSkip).firstOrNull;
    return EntryForm._(services, tracker, chosen, entries, timer, editing);
  }

  final AppServices _services;
  Tracker _tracker;
  LogicalDate _day;
  List<Entry> _entries;
  TimerState? _timer;
  Entry? _editing;
  bool _dirty = false;
  bool _saving = false;
  bool _justSaved = false;
  bool _picking = false;
  bool _disposed = false;

  /// The values being filled in.
  late final EntryInputs inputs = EntryInputs(
    clock: _services.clock,
    tracker: () => _tracker,
    day: () => _day,
    logicalDay: () => _services.logicalDay,
    onEdited: _handleEdit,
    onChanged: notifyListeners,
  );

  final List<StreamSubscription<Object?>> _subscriptions = <StreamSubscription<Object?>>[];
  StreamSubscription<List<Entry>>? _daySubscription;

  /// The tracker being logged.
  Tracker get tracker => _tracker;

  /// The fields, the primary one first.
  List<FieldDefinition> get fields => <FieldDefinition>[
    ?_tracker.primaryField,
    for (final field in _tracker.fields)
      if (field.id != _tracker.primaryFieldId) field,
  ];

  /// The logical day being logged.
  LogicalDate get day => _day;

  /// The current logical day.
  LogicalDate get today => _services.today;

  /// The entries of [day], the last logged first, without skip markers.
  List<Entry> get logs => <Entry>[
    for (final entry in _entries.reversed)
      if (!entry.isSkip) entry,
  ];

  /// How [day] stands: total, goal in force and whether it is skipped.
  DayResult get result => TrackerScorer(tracker: _tracker, entries: _entries).on(_day);

  /// Whether [day] is marked skipped.
  bool get isSkipped => _entries.any((entry) => entry.isSkip);

  /// Whether skipping [day] would mean anything: only a day with a goal is
  /// counted at all.
  bool get canSkip => !isSkipped && (result.config?.hasGoal ?? false);

  /// Whether the tracker holds one entry per day.
  bool get isOnce => _tracker.entryMode == EntryMode.once;

  /// The stored entry being edited, or `null` for a new one.
  Entry? get editing => _editing;

  /// Whether the last thing that happened was a successful save.
  bool get justSaved => _justSaved;

  /// Whether the calendar is open.
  bool get isPicking => _picking;

  /// The live timer of this tracker.
  TimerState? get timer => _timer;

  /// Whether this tracker is being timed.
  bool get isTiming => _timer != null;

  /// Whether to offer the timer: today only, for a new session.
  bool get canStartTimer =>
      _tracker.timerField != null &&
      !isTiming &&
      _day == today &&
      !_picking &&
      (isOnce || _editing == null);

  Entry? get _single => isOnce ? logs.firstOrNull : null;

  /// The field the number pad types into, or `null` when no pad is needed.
  FieldDefinition? get padField => _picking ? null : inputs.padField;

  void _handleEdit() {
    _dirty = true;
    _justSaved = false;
    notifyListeners();
  }

  /// Whether everything needed is there and valid.
  bool get canSave {
    final primary = _tracker.primaryField;
    if (_saving || primary == null) return false;
    for (final field in _tracker.fields) {
      if (inputs.problemOf(field) != null) return false;
    }
    return switch (inputs.valueOf(primary)) {
      null => false,
      // Zero says something only under a limit: a clean day. Elsewhere it is
      // wheels nobody has turned.
      DurationValue(:final duration) =>
        duration > Duration.zero || _tracker.goal.type == GoalType.atMost,
      MultiSelectValue(:final optionIds) => optionIds.isNotEmpty,
      TextValue(:final text) => text.isNotEmpty,
      _ => true,
    };
  }

  // The day.

  /// Opens or closes the calendar.
  void togglePicking() {
    _picking = !_picking;
    notifyListeners();
  }

  /// Moves to [next], if it is not in the future.
  Future<void> selectDay(LogicalDate next) async {
    if (next.isAfter(today)) return;
    final entries = await _services.repositories.entries.inRange(
      next,
      next,
      trackerId: _tracker.id,
    );
    if (_disposed) return;
    final changed = next != _day;
    _picking = false;
    _justSaved = false;
    if (changed) {
      final wasEditing = _editing != null;
      _day = next;
      _entries = entries;
      // Values typed for a new entry go along to the other day; those of a
      // stored entry stay with it.
      if (isOnce || wasEditing) {
        if (_single != null || wasEditing) _load(_single);
      }
      _follow();
    }
    notifyListeners();
  }

  void _follow() {
    unawaited(_daySubscription?.cancel());
    _daySubscription = _services.repositories.entries
        .watchRange(_day, _day, trackerId: _tracker.id)
        .listen(_handleEntries);
  }

  void _handleEntries(List<Entry> next) {
    _entries = next;
    final editing = _editing;
    if (isOnce) {
      if (!_dirty && _single != editing) _load(_single);
    } else if (editing != null && !next.any((entry) => entry.id == editing.id)) {
      _load(null);
    }
    notifyListeners();
  }

  void _load(Entry? entry) {
    _editing = entry;
    _dirty = false;
    inputs.load(entry);
  }

  /// Puts a stored [entry] into the form.
  void edit(Entry entry) {
    _load(entry);
    _justSaved = false;
    notifyListeners();
  }

  /// Leaves the entry being edited as it was.
  void cancelEdit() {
    _load(_single);
    notifyListeners();
  }

  // Actions.

  /// Stores the values. False when they could not be stored, because the
  /// tracker or the entry is gone.
  Future<bool> save() async {
    if (!canSave) return false;
    _saving = true;
    notifyListeners();
    final editing = _editing;
    final values = <String, FieldValue>{
      for (final field in _tracker.fields) field.id: ?inputs.valueOf(field),
    };
    final primary = values[_tracker.primaryFieldId];
    final at = primary is TimeRangeValue ? primary.end : null;
    try {
      if (editing == null) {
        await _services.entryService.log(trackerId: _tracker.id, values: values, day: _day, at: at);
      } else {
        await _services.entryService.update(editing.id, values: values, at: at);
        await _services.entryService.unmarkDaySkipped(_tracker.id, _day);
      }
      final entries = await _services.repositories.entries.inRange(
        _day,
        _day,
        trackerId: _tracker.id,
      );
      if (_disposed) return true;
      _entries = entries;
      _load(_single);
      _justSaved = true;
      return true;
    } on RecordNotFoundException {
      return false;
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Deletes [entry]; the token brings it back.
  Future<UndoToken> delete(Entry entry) async {
    final token = await _services.entryService.delete(entry.id);
    if (_disposed) return token;
    _justSaved = false;
    if (_editing?.id == entry.id) _load(null);
    notifyListeners();
    return token;
  }

  /// Marks [day] skipped, or takes the mark off.
  Future<void> setSkipped(bool skipped) => skipped
      ? _services.entryService.markDaySkipped(_tracker.id, _day)
      : _services.entryService.unmarkDaySkipped(_tracker.id, _day);

  /// The days from [first] to [last] that hold something: true for a day
  /// with entries, false for a skipped one.
  Future<Map<LogicalDate, bool>> marksBetween(LogicalDate first, LogicalDate last) async {
    final marks = <LogicalDate, bool>{};
    for (final entry in await _services.repositories.entries.inRange(
      first,
      last,
      trackerId: _tracker.id,
    )) {
      marks[entry.day] = (marks[entry.day] ?? false) || !entry.isSkip;
    }
    return marks;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_daySubscription?.cancel());
    inputs.dispose();
    super.dispose();
  }
}
