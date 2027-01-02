import '../../core/time/logical_day.dart';
import '../models/auto_fill.dart';
import '../models/entry.dart';
import '../models/field.dart';
import '../models/field_value.dart';
import '../models/goal.dart';
import '../models/scoring_config.dart';
import '../models/tracker.dart';
import '../scoring/tracker_scorer.dart';

/// What the device reported, of the things that matter for time in apps.
enum UsageKind {
  /// An activity came to the front.
  resumed,

  /// An activity left the front (paused or stopped).
  left,

  /// Nothing can be in use: the screen went off, the lock screen came up or
  /// the device shut down.
  away,

  /// The device started: what was open before ended at a time nobody knows.
  restarted,
}

/// One event of the device's usage history. Held in memory only.
class UsageEvent {
  /// Creates an event.
  const UsageEvent(this.kind, this.at, {this.package = '', this.activity = ''});

  /// What happened.
  final UsageKind kind;

  /// When.
  final DateTime at;

  /// The app, for [UsageKind.resumed] and [UsageKind.left].
  final String package;

  /// The screen of that app.
  final String activity;
}

/// The time each app was in front on each logical day, from [events] in the
/// order they happened.
///
/// One app is in front at a time: the last activity to resume, until it
/// leaves, another resumes (which covers a missing pause), or the screen goes
/// away. A session across the start of a day is split between the two days.
/// What is still open ends at [now]. A leave with no resume before it, and
/// whatever was open at a restart, count for nothing. The apps in [excluded]
/// (launcher, system UI) take the front but are not counted.
Map<LogicalDate, Map<String, Duration>> usageByDay(
  Iterable<UsageEvent> events, {
  required LogicalDay day,
  required DateTime now,
  Set<String> excluded = const <String>{},
}) {
  final result = <LogicalDate, Map<String, Duration>>{};
  UsageEvent? front;

  void close(DateTime at) {
    final open = front;
    front = null;
    if (open == null || excluded.contains(open.package)) return;
    var from = open.at;
    while (from.isBefore(at)) {
      final date = day.dateOf(from);
      final end = day.endOf(date);
      final to = end.isBefore(at) ? end : at;
      final apps = result[date] ??= <String, Duration>{};
      apps[open.package] = (apps[open.package] ?? Duration.zero) + to.difference(from);
      from = to;
    }
  }

  for (final event in events) {
    switch (event.kind) {
      case UsageKind.resumed:
        close(event.at);
        front = event;
      case UsageKind.left:
        if (front?.package == event.package && front?.activity == event.activity) close(event.at);
      case UsageKind.away:
        close(event.at);
      case UsageKind.restarted:
        front = null;
    }
  }
  close(now);
  return result;
}

/// The screen time of one logical day, with no word of which apps.
class ScreenDay {
  /// Creates a day.
  const ScreenDay({required this.day, required this.total, this.limit, this.isFinal = false});

  /// The day.
  final LogicalDate day;

  /// The time in apps.
  final Duration total;

  /// The limit that was in force that day, or `null` for none.
  final Duration? limit;

  /// Whether the day was read after it had ended: it is never read again.
  final bool isFinal;

  /// Whether the limit was passed.
  bool get isOver => limit != null && total > limit!;

  @override
  bool operator ==(Object other) =>
      other is ScreenDay &&
      other.day == day &&
      other.total == total &&
      other.limit == limit &&
      other.isFinal == isFinal;

  @override
  int get hashCode => Object.hash(day, total, limit, isFinal);
}

/// The limit from a day on; `null` is no limit.
class LimitChange {
  /// Creates a change.
  const LimitChange(this.from, this.limit);

  /// The first day it applies to.
  final LogicalDate from;

  /// The limit.
  final Duration? limit;
}

/// The limit in force on [day] by [changes], which are oldest first.
Duration? limitOn(List<LimitChange> changes, LogicalDate day) {
  Duration? found;
  for (final change in changes) {
    if (change.from.isAfter(day)) break;
    found = change.limit;
  }
  return found;
}

/// [changes] with [limit] in force from [today] on. Earlier days keep theirs.
List<LimitChange> withLimit(List<LimitChange> changes, LogicalDate today, Duration? limit) {
  final before = <LimitChange>[
    for (final change in changes)
      if (change.from.isBefore(today)) change,
  ];
  return <LimitChange>[...before, if (limitOn(before, today) != limit) LimitChange(today, limit)];
}

bool _countsScreenTime(TrackerScorer scorer, LogicalDate day) {
  bool isFilled() =>
      scorer.entriesOn(day).any((entry) => entry.filled?.source == AutoFillSource.screenTime);
  if (scorer.tracker.autoFill != AutoFillSource.screenTime && !isFilled()) return false;
  final result = scorer.on(day);
  return result.isScheduled && result.hasData;
}

const String _id = '@screen-time';

/// The days with a limit, scored as an "at most" goal is, to stand beside the
/// trackers in the overall adherence; `null` when no day had a limit.
///
/// It is not a tracker the user has: add it to `Adherence`, never to a list of
/// trackers. A day with no record, or no limit, is untracked and counts
/// neither way.
///
/// [beside] are the trackers it will stand with. On a day when one of them
/// was scored for the time in apps, the limit steps back: the same time must
/// not count twice, and the user's own tracker says more.
TrackerScorer? screenScorer(
  Iterable<ScreenDay> days, {
  Iterable<TrackerScorer> beside = const <TrackerScorer>[],
}) {
  final limited = <ScreenDay>[
    for (final day in days)
      if (day.limit != null && !beside.any((scorer) => _countsScreenTime(scorer, day.day))) day,
  ];
  if (limited.isEmpty) return null;
  final untimed = DateTime.utc(1970);
  return TrackerScorer(
    tracker: Tracker(
      id: _id,
      name: '',
      icon: '',
      color: 0xFFFFFFFF,
      fields: const <FieldDefinition>[FieldDefinition(id: _id, name: '', type: FieldType.duration)],
      primaryFieldId: _id,
      createdAt: untimed,
      updatedAt: untimed,
    ),
    entries: <Entry>[
      for (final day in limited)
        Entry(
          id: '$_id ${day.day}',
          trackerId: _id,
          day: day.day,
          // No moment in the day: it counts from its start on the day's line.
          loggedAt: untimed,
          createdAt: untimed,
          updatedAt: untimed,
          values: <String, FieldValue>{_id: DurationValue(day.total)},
          snapshot: ScoringConfig(
            primaryFieldId: _id,
            primaryFieldType: FieldType.duration,
            goal: Goal.atMost(day.limit!.inSeconds.toDouble()),
          ),
        ),
    ],
  );
}
