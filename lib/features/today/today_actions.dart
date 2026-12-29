import '../../app/app_scope.dart';
import '../../domain/models/models.dart';

/// Takes back what a quick action did.
typedef TakeBack = Future<void> Function();

/// The one-tap entries of the Today screen. The timer has its own actions in
/// `features/entry/timer/`.
///
/// They run one after another, so two fast taps on a "+1" both count, in a
/// "once a day" tracker too.
class TodayActions {
  /// Creates the actions over the app's services.
  TodayActions(this._app);

  final AppServices _app;
  Future<void> _last = Future<void>.value();

  Future<T> _inOrder<T>(Future<T> Function() action) {
    final result = _last.then((_) => action());
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<List<Entry>> _logs(String trackerId, LogicalDate day) async => <Entry>[
    for (final entry in await _app.repositories.entries.inRange(day, day, trackerId: trackerId))
      if (!entry.isSkip) entry,
  ];

  /// Takes back the logging of [entry]: a new entry goes, and one that was
  /// updated gets its values from [before] back.
  Future<void> _unlog(Entry entry, List<Entry> before) async {
    for (final old in before) {
      if (old.id != entry.id) continue;
      await _app.entryService.update(old.id, values: old.values, at: old.loggedAt);
      return;
    }
    await _app.entryService.delete(entry.id);
  }

  /// Adds one to the number of [tracker] today.
  Future<TakeBack> addOne(Tracker tracker) => _inOrder(() async {
    final day = _app.today;
    final fieldId = tracker.primaryFieldId;
    final before = await _logs(tracker.id, day);
    var value = 1.0;
    if (tracker.entryMode == EntryMode.once && before.isNotEmpty) {
      if (before.last.values[fieldId] case NumberValue(value: final old)) value += old;
    }
    final entry = await _app.entryService.log(
      trackerId: tracker.id,
      values: <String, FieldValue>{fieldId: NumberValue(value)},
      day: day,
    );
    return () => _inOrder(() => _unlog(entry, before));
  });

  /// Marks a yes/no [tracker] done today, or takes the mark away. Entries
  /// that hold nothing but the mark go with it; others keep their fields.
  Future<void> setDone(Tracker tracker, {required bool done}) => _inOrder(() async {
    final day = _app.today;
    final fieldId = tracker.primaryFieldId;
    if (done) {
      await _app.entryService.log(
        trackerId: tracker.id,
        values: <String, FieldValue>{fieldId: const YesNoValue(true)},
        day: day,
      );
      return;
    }
    for (final entry in await _logs(tracker.id, day)) {
      if (entry.values[fieldId] != const YesNoValue(true)) continue;
      if (entry.values.length == 1) {
        await _app.entryService.delete(entry.id);
      } else {
        await _app.entryService.update(
          entry.id,
          values: <String, FieldValue>{...entry.values, fieldId: const YesNoValue(false)},
        );
      }
    }
  });
}
