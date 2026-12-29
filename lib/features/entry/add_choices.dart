import '../../domain/models/models.dart';
import '../../domain/scoring/scoring.dart';

/// Which trackers the quick-add sheet offers, and in what order.
///
/// First what today still asks for, then what was logged most recently, then
/// the rest in the user's own order.
class AddChoices {
  /// Orders [trackers]. [entries] are those of the last two weeks, which
  /// covers the whole current week for "N times per week" schedules.
  AddChoices({
    required List<Tracker> trackers,
    required List<Entry> entries,
    required LogicalDate today,
  }) {
    final byTracker = <String, List<Entry>>{};
    for (final entry in entries) {
      (byTracker[entry.trackerId] ??= <Entry>[]).add(entry);
    }
    final due = <Tracker>[];
    final recent = <Tracker, DateTime>{};
    final rest = <Tracker>[];
    for (final tracker in trackers) {
      final own = byTracker[tracker.id] ?? const <Entry>[];
      final scorer = TrackerScorer(tracker: tracker, entries: own);
      if (scorer.on(today).isMet) _met.add(tracker.id);
      if (scorer.isDueOn(today)) {
        due.add(tracker);
        continue;
      }
      DateTime? last;
      for (final entry in own) {
        if (!entry.isSkip && (last == null || entry.loggedAt.isAfter(last))) last = entry.loggedAt;
      }
      if (last == null) {
        rest.add(tracker);
      } else {
        recent[tracker] = last;
      }
    }
    _ordered = <Tracker>[
      ...due,
      ...recent.keys.toList()..sort((a, b) => recent[b]!.compareTo(recent[a]!)),
      ...rest,
    ];
  }

  late final List<Tracker> _ordered;
  final Set<String> _met = <String>{};

  /// How many targets show before a search: two rows.
  static const int most = 8;

  /// Whether there is no tracker at all.
  bool get isEmpty => _ordered.isEmpty;

  /// Whether there are more trackers than targets.
  bool get needsSearch => _ordered.length > most;

  /// Whether [tracker]'s goal is met today.
  bool isMet(Tracker tracker) => _met.contains(tracker.id);

  /// The tracker with [id], or `null`.
  Tracker? byId(String id) => _ordered.where((tracker) => tracker.id == id).firstOrNull;

  /// The trackers whose name holds [query], or the first [most] when it is
  /// blank.
  List<Tracker> matching(String query) {
    final wanted = plain(query);
    if (wanted.isEmpty) return _ordered.take(most).toList();
    return <Tracker>[
      for (final tracker in _ordered)
        if (plain(tracker.name).contains(wanted)) tracker,
    ];
  }

  /// [text] without what people leave out when they search: case, Arabic
  /// vowel marks and the variants of alef, yeh and teh marbuta.
  static String plain(String text) => text
      .trim()
      .toLowerCase()
      .replaceAll(RegExp('[\u064B-\u0652\u0670\u0640]'), '')
      .replaceAll(RegExp('[\u0622\u0623\u0625\u0671]'), '\u0627')
      .replaceAll('\u0649', '\u064A')
      .replaceAll('\u0629', '\u0647');
}
