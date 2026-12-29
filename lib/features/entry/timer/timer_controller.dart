import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../data/services/service_lanes.dart';
import '../../../data/services/services.dart';
import '../../../domain/models/models.dart';
import '../../tasks/timer/live_timer.dart';

/// What finishing the timer produced.
class TimerFinish {
  /// Bundles the outcome.
  const TimerFinish({
    required this.entry,
    required this.tracker,
    required this.elapsed,
    required this.undo,
  });

  /// The entry that was logged.
  final Entry entry;

  /// The tracker it was logged to.
  final Tracker tracker;

  /// How long the session counted.
  final Duration elapsed;

  /// Takes the entry back and lets the timer go on as if it had never been
  /// finished.
  final UndoToken undo;
}

/// Finishing and discarding the live timer of a tracker, both with undo.
///
/// The two are here rather than on `TimerService` because undoing them puts
/// the stored timer back, which the service has no call for.
class TimerActions {
  /// Creates the actions over [services].
  const TimerActions(this._services);

  final AppServices _services;

  /// What finishing the session [state] of [tracker] would replace, given the
  /// [entries] of its day: the value a "once a day" tracker already holds
  /// there. `null` when the session is simply added.
  static FieldValue? replacedValue({
    required Tracker tracker,
    required TimerState state,
    required List<Entry> entries,
  }) {
    if (tracker.entryMode != EntryMode.once) return null;
    // The last one, as `EntryService.log` picks it.
    return entries.where((entry) => !entry.isSkip).lastOrNull?.values[state.fieldId];
  }

  /// Reads what finishing the timer of the tracker now would replace, if
  /// anything.
  Future<FieldValue?> valueAtRisk(String trackerId) async {
    final state = await _services.repositories.timers.of(trackerId);
    if (state == null) return null;
    final tracker = await _services.repositories.trackers.get(trackerId);
    if (tracker == null || tracker.isDeleted) return null;
    final entries = await _services.repositories.entries.inRange(
      state.day,
      state.day,
      trackerId: state.trackerId,
    );
    return replacedValue(tracker: tracker, state: state, entries: entries);
  }

  /// Ends the timer of the tracker and logs it. `null` when there was nothing
  /// to finish.
  Future<TimerFinish?> finish(String trackerId) async {
    final state = await _services.repositories.timers.of(trackerId);
    if (state == null) return null;
    // A "once a day" tracker's entry is replaced, not added: keep what it
    // held for the undo.
    final before = <String, Entry>{
      for (final entry in await _services.repositories.entries.inRange(
        state.day,
        state.day,
        trackerId: state.trackerId,
      ))
        entry.id: entry,
    };
    final skips = <String>[
      for (final entry in before.values)
        if (entry.isSkip) entry.id,
    ];
    final elapsed = state.elapsed(_services.clock.now());
    final entry = await _services.timerService.finish(trackerId);
    if (entry == null) return null;
    final tracker = await _services.repositories.trackers.get(entry.trackerId);
    if (tracker == null) return null;
    final replaced = before[entry.id];
    return TimerFinish(
      entry: entry,
      tracker: tracker,
      elapsed: elapsed,
      undo: UndoToken(() async {
        // The tracker is being timed anew: there is no room for the old timer,
        // and its time stays logged rather than being lost.
        if (!await _restore(state)) return;
        if (replaced == null) {
          await _services.entryService.delete(entry.id);
        } else {
          await _services.entryService.revert(replaced);
        }
        // Logging took the day's skipped marks away: bring back the same ones.
        for (final mark in skips) {
          await _services.entryService.restore(mark);
        }
      }),
    );
  }

  /// Throws the timer of the tracker away. `null` when there was none.
  ///
  /// Undoing brings it back. If the tracker is being timed anew by then, there
  /// is no room for it, and the session is logged as it stood instead, so the
  /// time is never lost.
  Future<UndoToken?> discard(String trackerId) async {
    final state = await _services.repositories.timers.of(trackerId);
    if (state == null) return null;
    await _services.timerService.discard(trackerId);
    final session = state.finish(_services.clock.now());
    return UndoToken(() async {
      if (await _restore(state)) return;
      final tracker = await _services.repositories.trackers.get(state.trackerId);
      final field = tracker?.field(state.fieldId);
      if (tracker == null || tracker.isDeleted || field == null || !field.type.isTimed) return;
      await _services.entryService.log(
        id: state.id,
        trackerId: tracker.id,
        values: <String, FieldValue>{field.id: session.toValue(field.type)},
        at: session.endedAt,
        day: session.day,
      );
    });
  }

  /// Puts [state] back in front, unless its tracker is being timed anew (false
  /// then). A timer is only a start instant, so it goes on as if nothing had
  /// happened.
  Future<bool> _restore(TimerState state) =>
      runInLane(_services.repositories, ServiceLane.timer, () async {
        final repo = _services.repositories.timers;
        if (await repo.of(state.trackerId) != null) return false;
        _services.frontTimer.show(LiveTrackerTimer.idOf(state.trackerId));
        await repo.save(state);
        return true;
      });
}

/// The live timer of one tracker, for any screen that shows it in full.
///
/// It holds no count of its own: [elapsed] is worked out from the stored
/// start and the clock each time, so it is right after a restart and after
/// the app was in the background. Every controller follows the same stored
/// timer, so a screen makes its own and disposes it. Listeners are told when
/// the timer starts, pauses, resumes or ends, when its tracker or
/// [valueAtRisk] changes, and when the app comes back to the foreground; not
/// every second. Show the
/// time with a `RollingClock`, which keeps the seconds itself.
class TimerController extends ChangeNotifier {
  /// Follows the timer of the tracker with [trackerId].
  TimerController(this._services, this.trackerId) {
    _states = _services.repositories.timers.watchAll().listen(
      (all) => _handleState(all.where((state) => state.trackerId == trackerId).firstOrNull),
    );
    _lifecycle = AppLifecycleListener(onResume: notifyListeners);
  }

  final AppServices _services;

  /// The tracker whose timer this is.
  final String trackerId;

  late final StreamSubscription<List<TimerState>> _states;
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<Tracker?>? _trackers;
  StreamSubscription<List<Entry>>? _entries;

  /// The entries of the session's day; `null` until they have been read.
  List<Entry>? _dayEntries;
  TimerState? _state;
  Tracker? _tracker;
  bool _ready = false;

  /// Whether the stored timer has been read. Until then [isLive] is false
  /// without meaning that there is no timer.
  bool get isReady => _ready;

  /// The stored timer, or `null` when none is live.
  TimerState? get state => _tracker == null ? null : _state;

  /// The tracker being timed, or `null` when no timer is live.
  Tracker? get tracker => _state == null ? null : _tracker;

  /// Whether a timer is running or paused.
  bool get isLive => state != null;

  /// Whether time is being counted.
  bool get isRunning => state?.isRunning ?? false;

  /// The time counted so far; zero when no timer is live.
  Duration elapsed() => state?.elapsed(_services.clock.now()) ?? Duration.zero;

  /// What finishing would replace: the value a "once a day" tracker already
  /// holds for the session's day. Say so before the user finishes.
  FieldValue? get valueAtRisk {
    final (state, tracker, entries) = (this.state, _tracker, _dayEntries);
    if (state == null || tracker == null || entries == null) return null;
    return TimerActions.replacedValue(tracker: tracker, state: state, entries: entries);
  }

  /// Pauses. Harmless when paused already.
  Future<void> pause() => _services.timerService.pause(trackerId);

  /// Resumes. Harmless when running already.
  Future<void> resume() => _services.timerService.resume(trackerId);

  /// Logs the session; see [TimerActions.finish].
  Future<TimerFinish?> finish() => TimerActions(_services).finish(trackerId);

  /// Throws the session away; see [TimerActions.discard].
  Future<UndoToken?> discard() => TimerActions(_services).discard(trackerId);

  void _handleState(TimerState? next) {
    final before = _state;
    if (_ready && next == before) return;
    _state = next;
    if (next != null && next.day == before?.day) {
      if (_ready) notifyListeners();
      return;
    }
    unawaited(_trackers?.cancel());
    unawaited(_entries?.cancel());
    _trackers = null;
    _entries = null;
    _tracker = null;
    _dayEntries = null;
    if (next == null) {
      _ready = true;
      notifyListeners();
      return;
    }
    var trackerRead = false;
    void tell() {
      // One notification once both are in, so nothing shows half a state.
      if (!trackerRead || _dayEntries == null) return;
      _ready = true;
      notifyListeners();
    }

    _trackers = _services.repositories.trackers.watch(next.trackerId).listen((tracker) {
      trackerRead = true;
      _tracker = tracker == null || tracker.isDeleted ? null : tracker;
      tell();
    });
    _entries = _services.repositories.entries
        .watchRange(next.day, next.day, trackerId: next.trackerId)
        .listen((entries) {
          final risk = valueAtRisk;
          final first = _dayEntries == null;
          _dayEntries = entries;
          if (first || valueAtRisk != risk) tell();
        });
  }

  @override
  void dispose() {
    unawaited(_states.cancel());
    unawaited(_trackers?.cancel());
    unawaited(_entries?.cancel());
    _lifecycle.dispose();
    super.dispose();
  }
}
