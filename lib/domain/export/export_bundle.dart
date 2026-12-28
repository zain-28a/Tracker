import '../models/category.dart';
import '../models/entry.dart';
import '../models/json.dart';
import '../models/tracker.dart';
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
    this.timer,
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

  /// The live timer, if one was running or paused.
  final TimerState? timer;

  /// The settings map (`AppSettings.toMap`), if exported.
  final JsonMap? settings;

  @override
  bool operator ==(Object other) =>
      other is ExportBundle &&
      sameInstant(other.exportedAt, exportedAt) &&
      sameItems(other.trackers, trackers) &&
      sameItems(other.categories, categories) &&
      sameItems(other.entries, entries) &&
      other.timer == timer &&
      _sameMap(other.settings, settings);

  @override
  int get hashCode =>
      Object.hash(instantHash(exportedAt), trackers.length, categories.length, entries.length);

  static bool _sameMap(JsonMap? a, JsonMap? b) {
    if (a == null || b == null) return a == b;
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || b[e.key] != e.value) return false;
    }
    return true;
  }
}
