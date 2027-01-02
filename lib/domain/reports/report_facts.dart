import 'dart:math' as math;

import '../insights/insights.dart';
import '../models/models.dart';
import '../screen_time/screen_time.dart';
import '../scoring/scoring.dart';
import '../tasks/tasks.dart';
import 'fact.dart';
import 'language.dart';
import 'stable_hash.dart';

/// Everything worth saying about one finished week or month, read from what
/// was known when it ended.
class ReportFacts {
  ReportFacts._({
    required this.kind,
    required this.span,
    required this.facts,
    required this.adherence,
    required this.activeDays,
  });

  /// The facts of the [kind] period that holds [span], or `null` when there is
  /// nothing in it to report. [trackers] are the ones in use and the archived
  /// ones. Nothing logged after the period is looked at.
  static ReportFacts? gather({
    required ReportKind kind,
    required DateSpan span,
    required List<Tracker> trackers,
    required Iterable<Entry> entries,
    required Iterable<Task> tasks,
    required Iterable<TaskSession> sessions,
    required LogicalDay rule,
    Iterable<ScreenDay> screenDays = const <ScreenDay>[],
  }) {
    final histories = TrackerHistory.all(
      trackers,
      entries.where((entry) => !entry.day.isAfter(span.last)),
    );
    final gatherer = _Gatherer(
      kind: kind,
      span: span,
      histories: histories,
      tasks: tasks.where((task) => !task.isDeleted).toList(),
      sessions: sessions.where((session) => !session.day.isAfter(span.last)).toList(),
      rule: rule,
      screen: screenScorer(
        screenDays.where((day) => !day.day.isAfter(span.last)),
        beside: histories.map((h) => h.scorer),
      ),
    )..run();
    if (!gatherer.facts.any((fact) => fact.kind.role == ReportRole.opening)) return null;
    return ReportFacts._(
      kind: kind,
      span: span,
      facts: gatherer.facts,
      adherence: gatherer.now.adherence,
      activeDays: gatherer.activeDays,
    );
  }

  /// The period that a report of [kind] about [date] covers.
  static DateSpan spanOf(ReportKind kind, LogicalDate date) =>
      kind == ReportKind.week ? DateSpan.weekOf(date) : DateSpan.monthOf(date);

  /// A week or a month.
  final ReportKind kind;

  /// Its days.
  final DateSpan span;

  /// What can be said, in no particular order.
  final List<Fact> facts;

  /// Overall adherence, or `null` when no goal was due.
  final double? adherence;

  /// Days with an entry or a finished task.
  final int activeDays;

  /// Raise it when a phrase is added in the middle of a list or removed, so
  /// that kept reports, which point at phrases by number, are written again.
  static const int phrasesVersion = 1;

  /// Changes when anything a report could say does.
  late final String fingerprint = stableHash(
    '$phrasesVersion $kind $span $activeDays ${facts.map((fact) => fact.signature).join('|')}',
  ).toRadixString(16);
}

class _Gatherer {
  _Gatherer({
    required this.kind,
    required this.span,
    required this.histories,
    required this.tasks,
    required this.sessions,
    required this.rule,
    this.screen,
  });

  final ReportKind kind;
  final DateSpan span;
  final List<TrackerHistory> histories;
  final List<Task> tasks;
  final List<TaskSession> sessions;
  final LogicalDay rule;

  /// The screen time limit's days, which count in the overall adherence.
  final TrackerScorer? screen;

  final List<Fact> facts = <Fact>[];

  /// The day after the period: everything is seen from its first moment.
  late final LogicalDate today = span.last.next;
  late final DateTime moment = rule.startOf(today).add(const Duration(minutes: 1));
  late final DateSpan before = ReportFacts.spanOf(kind, span.first.previous);
  late final SpanSummary now = SpanSummary.of(histories, span, today, also: screen)!;
  late final SpanSummary then = SpanSummary.of(histories, before, today, also: screen)!;
  late final List<TrackerScorer> scorers = <TrackerScorer>[
    for (final h in histories) h.scorer,
    ?screen,
  ];
  late final TaskInsight taskInsight = TaskInsight.of(
    tasks,
    sessions,
    span,
    now: moment,
    rule: rule,
  )!;
  late final int activeDays = <LogicalDate>{
    for (final history in histories)
      for (final entry in history.entries)
        if (!entry.isSkip && span.contains(entry.day)) entry.day,
    for (final task in taskInsight.finished) task.completion!.day,
  }.length;

  /// Scored days needed on both sides before two periods are compared.
  int get minScored => kind == ReportKind.week ? 3 : 7;

  int percent(double value) => (value * 100).round();

  void run() {
    _overall();
    _goals();
    _amounts();
    _records();
    _runs();
    _days();
    _tasks();
    _patterns();
    _endings();
  }

  void add(
    FactKind kind,
    double interest, {
    Map<String, FactValue> values = const <String, FactValue>{},
    String? trackerId,
    String? otherId,
    Iterable<LogicalDate> days = const <LogicalDate>[],
    Iterable<Task> tasks = const <Task>[],
    bool isUnique = true,
    bool isWhole = false,
  }) => facts.add(
    Fact(
      kind,
      values: values,
      interest: interest.clamp(0.0, 1.0),
      trackerId: trackerId,
      otherId: otherId,
      days: days.toList(),
      taskIds: <String>[for (final task in tasks) task.id],
      isUnique: isUnique,
      isWhole: isWhole,
    ),
  );

  static CountValue count(int value) => CountValue(value);

  // Overall

  void _overall() {
    final adherence = now.adherence;
    if (adherence == null) {
      final entries = now.trackers.values.fold(0, (sum, tracker) => sum + tracker.entryCount);
      if (entries > 0) {
        add(FactKind.openNoGoals, 0.6, values: <String, FactValue>{'entries': count(entries)});
      } else if (taskInsight.finished.isNotEmpty) {
        add(
          FactKind.openTasks,
          0.6,
          values: <String, FactValue>{'finished': count(taskInsight.finished.length)},
          tasks: taskInsight.finished,
        );
      }
      return;
    }
    // Goals were due, but the user was not here.
    if (activeDays == 0) return;
    final value = percent(adherence);
    final level = <String, FactValue>{'percent': count(value), 'days': count(now.scoredDays)};
    final isFirst = !histories.any(
      (h) => h.entries.any((entry) => !entry.isSkip && entry.day.isBefore(span.first)),
    );
    final isFull = isMetScore(adherence) && now.scoredDays >= 3;
    if (isFull) {
      add(FactKind.openFull, 1, values: <String, FactValue>{'days': count(now.scoredDays)});
      return;
    }
    if (isFirst) {
      add(FactKind.openFirst, 0.9, values: level);
      return;
    }
    add(
      switch (value) {
        >= 85 => FactKind.openHigh,
        >= 65 => FactKind.openGood,
        >= 40 => FactKind.openMixed,
        _ => FactKind.openLow,
      },
      0.5,
      values: level,
    );
    final prior = then.adherence;
    if (prior == null || now.scoredDays < minScored || then.scoredDays < minScored) return;
    final difference = value - percent(prior);
    final points = <String, FactValue>{
      'prev': count(percent(prior)),
      'points': count(difference.abs()),
    };
    final weight = 0.4 + difference.abs() / 40;
    if (difference >= 5) {
      add(FactKind.openUp, weight, values: <String, FactValue>{'percent': count(value), ...points});
      add(FactKind.compareUp, weight, values: points);
    } else if (difference <= -5) {
      add(
        FactKind.openDown,
        weight,
        values: <String, FactValue>{'percent': count(value), ...points},
      );
      add(FactKind.compareDown, weight, values: points);
    } else if (difference.abs() <= 2) {
      add(FactKind.openFlat, 0.45, values: <String, FactValue>{'percent': count(value)});
      add(FactKind.compareFlat, 0.35, values: <String, FactValue>{'prev': count(percent(prior))});
    }
  }

  // Goals

  /// The goal that was due last in the period.
  Goal? _goalOf(TrackerHistory history) {
    Goal? goal;
    for (final day in history.scorer.between(span.first, span.last)) {
      if (day.isScheduled) goal = day.config!.effectiveGoal;
    }
    return goal;
  }

  /// Whether "more of it" and "falling short" make sense for this tracker.
  bool _growsTowardsGoal(TrackerHistory history) =>
      _goalOf(history)?.type == GoalType.atLeast &&
      (history.wantsMore || history.measure == MeasureKind.done);

  Iterable<LogicalDate> _scheduledDays(TrackerHistory history, {bool? met}) => <LogicalDate>[
    for (final day in history.scorer.between(span.first, span.last))
      if (day.isScheduled && (met == null || day.isMet == met)) day.day,
  ];

  /// Goals that slipped, for the suggestions, the worst first.
  final List<TrackerHistory> slipping = <TrackerHistory>[];

  void _goals() {
    final due = <TrackerHistory>[
      for (final history in histories)
        if (now.trackers[history.id]!.scheduled > 0) history,
    ];
    TrackerSpan nowOf(TrackerHistory h) => now.trackers[h.id]!;
    TrackerSpan thenOf(TrackerHistory h) => then.trackers[h.id]!;
    NameValue nameOf(TrackerHistory h) => NameValue(h.tracker.name);
    Map<String, FactValue> metOf(TrackerHistory h) => <String, FactValue>{
      'met': count(nowOf(h).met),
      'scheduled': count(nowOf(h).scheduled),
    };

    final isFull = facts.any((fact) => fact.kind == FactKind.openFull);
    if (!isFull && due.length > 1) {
      final full = due.where((h) => nowOf(h).met == nowOf(h).scheduled).toList()
        ..sort((a, b) => nowOf(b).scheduled.compareTo(nowOf(a).scheduled));
      if (full.length > 1) {
        final named = full.firstWhere(_growsTowardsGoal, orElse: () => full.first);
        add(
          FactKind.severalFull,
          0.75,
          values: <String, FactValue>{'name': nameOf(named), 'count': count(full.length)},
          trackerId: named.id,
        );
      } else if (full.length == 1) {
        final only = full.single;
        if (nowOf(only).scheduled >= 3 && _growsTowardsGoal(only)) {
          add(
            FactKind.trackerFull,
            0.8,
            values: <String, FactValue>{'name': nameOf(only), 'met': count(nowOf(only).met)},
            trackerId: only.id,
            days: _scheduledDays(only),
          );
        }
      } else {
        final ranked = due.toList()
          ..sort((a, b) => nowOf(b).adherence!.compareTo(nowOf(a).adherence!));
        final best = nowOf(ranked.first);
        final second = nowOf(ranked[1]);
        if (percent(best.adherence!) > percent(second.adherence!) &&
            best.adherence! >= 0.5 &&
            best.scheduled >= 3 &&
            best.met > 0) {
          add(
            FactKind.trackerBest,
            0.45 + best.adherence! * 0.2,
            values: <String, FactValue>{
              'name': nameOf(ranked.first),
              'percent': count(percent(best.adherence!)),
              ...metOf(ranked.first),
            },
            trackerId: ranked.first.id,
            days: _scheduledDays(ranked.first),
          );
        }
      }
    }

    // Changes from the period before. The largest is named as the largest, so
    // it must be so among all goals, or it is left out.
    final changes = <(TrackerHistory, double)>[
      for (final h in due)
        if (thenOf(h).adherence case final prior?) (h, nowOf(h).adherence! - prior),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    bool isFair(TrackerHistory h) =>
        nowOf(h).scheduled >= minScored &&
        thenOf(h).scheduled >= minScored &&
        _growsTowardsGoal(h) &&
        !TrackerChange(history: h, from: thenOf(h), to: nowOf(h)).goalChanged;
    bool isAlone(int index, int other) =>
        changes.length < 2 || percent(changes[index].$2) != percent(changes[other].$2);
    if (changes.isNotEmpty) {
      final (up, gain) = changes.first;
      // Starting to log at all is not a rise.
      if (gain >= 0.1 &&
          isFair(up) &&
          nowOf(up).met > 0 &&
          thenOf(up).entryCount > 0 &&
          isAlone(0, 1)) {
        add(
          FactKind.trackerUp,
          0.5 + gain * 0.6,
          values: <String, FactValue>{
            'name': nameOf(up),
            'points': count(percent(gain)),
            ...metOf(up),
          },
          trackerId: up.id,
          days: _scheduledDays(up),
        );
      }
      final (down, loss) = changes.last;
      if (loss <= -0.1 &&
          isFair(down) &&
          nowOf(down).met > 0 &&
          isAlone(changes.length - 1, changes.length - 2)) {
        add(
          FactKind.trackerDown,
          0.5 - loss * 0.6,
          values: <String, FactValue>{
            'name': nameOf(down),
            'points': count(percent(-loss)),
            ...metOf(down),
          },
          trackerId: down.id,
          days: _scheduledDays(down, met: false),
        );
        slipping.add(down);
      }
    }

    // Goals that were missed at least as often as met.
    int missed(TrackerHistory h) => nowOf(h).scheduled - nowOf(h).met;
    double missShare(TrackerHistory h) => missed(h) / nowOf(h).scheduled;
    final short = <TrackerHistory>[
      for (final h in due)
        if (nowOf(h).scheduled >= 3 && missShare(h) >= 0.5) h,
    ]..sort((a, b) => missShare(b).compareTo(missShare(a)));
    final logged = short.where((h) => nowOf(h).entryCount > 0 && _growsTowardsGoal(h));
    if (logged.firstOrNull case final worst?) {
      add(
        FactKind.trackerMissed,
        0.4 + missShare(worst) * 0.3,
        values: <String, FactValue>{
          'name': nameOf(worst),
          'missed': count(missed(worst)),
          'scheduled': count(nowOf(worst).scheduled),
        },
        trackerId: worst.id,
        days: _scheduledDays(worst, met: false),
        isWhole: nowOf(worst).met == 0,
        isUnique: due.every(
          (h) => h == worst || (missed(h) < missed(worst) && missShare(h) < missShare(worst)),
        ),
      );
      slipping.add(worst);
    }
    final silent = <TrackerHistory>[
      for (final h in due)
        if (nowOf(h).scheduled >= 3 && nowOf(h).entryCount == 0) h,
    ];
    if (silent.isNotEmpty) {
      // One that fell silent now says more than one that has long been so.
      final fresh = silent.where((h) => thenOf(h).entryCount > 0).firstOrNull;
      final named = fresh ?? silent.first;
      add(
        FactKind.trackerNone,
        fresh == null ? 0.35 : 0.65,
        values: <String, FactValue>{
          'name': nameOf(named),
          'scheduled': count(nowOf(named).scheduled),
        },
        trackerId: named.id,
        days: _scheduledDays(named),
      );
      if (_growsTowardsGoal(named)) slipping.add(named);
    }

    // Limits.
    for (final h in due) {
      if (_goalOf(h)?.type != GoalType.atMost) continue;
      final own = nowOf(h);
      if (own.scheduled < 3) continue;
      if (own.met * 2 > own.scheduled) {
        add(
          FactKind.limitKept,
          0.35 + own.met / own.scheduled * 0.3,
          values: <String, FactValue>{'name': nameOf(h), ...metOf(h)},
          trackerId: h.id,
          days: _scheduledDays(h, met: true),
        );
        continue;
      }
      final loggedDays = <DayResult>[
        for (final day in h.scorer.between(span.first, span.last))
          if (day.isScheduled && day.hasData) day,
      ];
      final over = loggedDays.where((day) => !day.isMet).map((day) => day.day).toList();
      if (over.length < 2 || over.length * 2 < loggedDays.length) continue;
      add(
        FactKind.limitOver,
        0.4 + over.length / loggedDays.length * 0.3,
        values: <String, FactValue>{
          'name': nameOf(h),
          'over': count(over.length),
          'days': count(loggedDays.length),
        },
        trackerId: h.id,
        days: over,
        isWhole: over.length == loggedDays.length,
      );
    }
  }

  // Amounts

  AmountValue _amount(TrackerHistory history, double value) => switch (history.measure) {
    MeasureKind.done => AmountValue(value, AmountKind.days),
    MeasureKind.rating => AmountValue(value, AmountKind.rating),
    MeasureKind.clock => AmountValue(value + rule.startHour * 60, AmountKind.clock),
    _ when history.type?.isTimed ?? false => AmountValue(value, AmountKind.time),
    _ => AmountValue(value, AmountKind.number, unit: history.tracker.primaryField?.unit),
  };

  void _amounts() {
    for (final h in histories) {
      if (h.measure != MeasureKind.sum || !h.wantsMore) continue;
      final own = now.trackers[h.id]!;
      final prior = then.trackers[h.id]!;
      final total = own.total;
      if (total == null || total <= 0) continue;
      final timed = h.type!.isTimed;
      final days = h.totals(span.first, span.last).keys;
      final hasGoal = own.scheduled > 0;
      if (!hasGoal && own.loggedDays >= 2) {
        add(
          timed ? FactKind.timeTotal : FactKind.amountTotal,
          0.3 + own.loggedDays / span.length * 0.15,
          values: <String, FactValue>{
            'name': NameValue(h.tracker.name),
            'total': _amount(h, total),
            'days': count(own.loggedDays),
          },
          trackerId: h.id,
          days: days,
        );
      }
      final old = prior.total;
      if (old == null || old <= 0 || own.loggedDays < 3 || prior.loggedDays < 3) continue;
      final change = total - old;
      final share = change / old;
      if (timed) {
        final enough = change.abs() >= 3600 && share.abs() >= 0.1;
        if (!enough) continue;
        add(
          change > 0 ? FactKind.timeMore : FactKind.timeLess,
          0.4 + math.min(share.abs(), 1) * 0.35,
          values: <String, FactValue>{
            'name': NameValue(h.tracker.name),
            'total': _amount(h, total),
            change > 0 ? 'gain' : 'loss': _amount(h, change.abs()),
          },
          trackerId: h.id,
          days: days,
        );
      } else if (share >= 0.15) {
        add(
          FactKind.amountMore,
          0.35 + math.min(share, 1) * 0.3,
          values: <String, FactValue>{
            'name': NameValue(h.tracker.name),
            'total': _amount(h, total),
            'prev': _amount(h, old),
          },
          trackerId: h.id,
          days: days,
        );
      }
    }
  }

  // Records and runs

  void _records() {
    for (final h in histories) {
      final logged = h.loggedDays(span.last).length;
      // A record among a hundred days says more than one among ten.
      final weight = 0.55 + math.min(logged / 100, 1) * 0.35;
      for (final record in PersonalRecords.of(h, today)) {
        final isNew = record.span.first == record.span.last
            ? span.contains(record.span.first)
            : record.span == span;
        if (!isNew) continue;
        final values = <String, FactValue>{
          'name': NameValue(h.tracker.name),
          'value': _amount(h, record.value),
        };
        switch (record.kind) {
          case RecordKind.bestDay:
            add(
              FactKind.recordDay,
              weight,
              values: <String, FactValue>{...values, 'date': DateValue(record.span.first)},
              trackerId: h.id,
              days: record.span.days,
            );
          case RecordKind.bestWeek when h.measure != MeasureKind.rating:
            add(FactKind.recordWeek, weight, values: values, trackerId: h.id, days: span.days);
          case RecordKind.longestSession:
            add(
              FactKind.recordSession,
              weight - 0.05,
              values: <String, FactValue>{...values, 'date': DateValue(record.span.first)},
              trackerId: h.id,
              days: record.span.days,
            );
          case RecordKind.bestWeek || RecordKind.lowestDay || RecordKind.longestRun:
            break;
        }
      }
    }
  }

  void _runs() {
    for (final h in histories) {
      if (h.isLimit) continue;
      final runs = RunHistory.of(h.scorer, today);
      final name = NameValue(h.tracker.name);
      if (runs.current case final run? when span.contains(run.span.last)) {
        final values = <String, FactValue>{'name': name, 'run': count(run.length)};
        // A first run is always the longest; it needs another to be a record.
        if (run.length >= 5 && runs.runs.length > 1 && runs.longest == run) {
          add(
            FactKind.recordRun,
            0.6 + math.min(run.length / 60, 0.3),
            values: values,
            trackerId: h.id,
            days: run.span.days,
          );
        } else if (run.length >= 7) {
          add(
            FactKind.runGoing,
            0.45 + math.min(run.length / 100, 0.3),
            values: values,
            trackerId: h.id,
            days: run.span.days,
          );
        }
      }
      if (!_growsTowardsGoal(h)) continue;
      for (final (i, miss) in runs.misses.indexed) {
        final back = miss.returnedOn;
        if (miss.length != 1 || back == null) continue;
        if (!span.contains(miss.span.first) || !span.contains(back)) continue;
        if (i >= runs.runs.length || runs.runs[i].length < 4) continue;
        add(
          FactKind.recovered,
          0.5,
          values: <String, FactValue>{
            'name': name,
            'date': DateValue(miss.span.first),
            'back': DateValue(back),
          },
          trackerId: h.id,
          days: <LogicalDate>[miss.span.first, back],
        );
        break;
      }
    }
  }

  // Days

  void _days() {
    if (facts.any((fact) => fact.kind == FactKind.openFull)) return;
    final overall = now.adherence;
    if (overall == null) return;
    final days = <(LogicalDate, double)>[
      for (final day in Adherence.series(scorers, span.first, span.last))
        if (day.value case final value?) (day.day, value),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    if (days.length < 4) return;
    final (best, bestValue) = days.first;
    if (bestValue >= 0.5 &&
        bestValue - overall >= 0.1 &&
        percent(bestValue) > percent(days[1].$2)) {
      add(
        FactKind.bestDay,
        0.35 + (bestValue - overall) * 0.5,
        values: <String, FactValue>{'date': DateValue(best), 'percent': count(percent(bestValue))},
        days: <LogicalDate>[best],
      );
    }
    final (worst, worstValue) = days.last;
    if (overall - worstValue >= 0.25 && percent(worstValue) < percent(days[days.length - 2].$2)) {
      final gap = days.fold<double>(0, (sum, day) => sum + 1 - day.$2);
      add(
        FactKind.worstDay,
        0.35 + (overall - worstValue) * 0.4,
        values: <String, FactValue>{
          'date': DateValue(worst),
          'percent': count(percent(worstValue)),
        },
        days: <LogicalDate>[worst],
        isUnique: (1 - worstValue) / gap > 0.5,
      );
    }
  }

  // Tasks

  void _tasks() {
    final planned = <Task>[
      for (final task in tasks)
        if (TaskAdherence.plannedDays(task).any(span.contains)) task,
    ];
    final left = taskInsight.slipped;
    final done = planned.length - left.length;
    final share = planned.isEmpty ? 0.0 : done / planned.length;
    if (planned.length >= 3) {
      if (left.isEmpty) {
        add(
          FactKind.tasksAll,
          0.6 + math.min(planned.length / 60, 0.2),
          values: <String, FactValue>{'planned': count(planned.length)},
          tasks: planned,
        );
      } else if (share >= 0.75) {
        add(
          FactKind.tasksMost,
          0.45,
          values: <String, FactValue>{'finished': count(done), 'planned': count(planned.length)},
          tasks: planned,
        );
      } else if (share < 0.6) {
        add(
          FactKind.tasksSlipped,
          0.45 + (1 - share) * 0.25,
          values: <String, FactValue>{
            'left': count(left.length),
            'finished': count(done),
            'planned': count(planned.length),
          },
          tasks: left,
          isWhole: done == 0,
        );
      }
    }
    if (taskInsight.deadlinesMissed.isNotEmpty) {
      add(
        FactKind.deadlinesMissed,
        0.7,
        values: <String, FactValue>{'missed': count(taskInsight.deadlinesMissed.length)},
        tasks: taskInsight.deadlinesMissed,
      );
      add(FactKind.startEarlier, 0.6, tasks: taskInsight.deadlinesMissed);
    } else if (taskInsight.deadlinesKept.isNotEmpty) {
      add(
        FactKind.deadlinesKept,
        0.5,
        values: <String, FactValue>{'kept': count(taskInsight.deadlinesKept.length)},
        tasks: taskInsight.deadlinesKept,
      );
    }
    final planDays = taskInsight.days.where((day) => day.planned > 0).toList();
    if (planDays.length >= 3 && share < 0.6) {
      final perDay = meanOf(planDays.map((day) => day.planned.toDouble())).round();
      final finished = meanOf(planDays.map((day) => day.finished.toDouble())).round();
      if (finished >= 2 && perDay > finished) {
        add(
          FactKind.fewerTasks,
          0.65,
          values: <String, FactValue>{'planned': count(perDay), 'finished': count(finished)},
          tasks: left,
        );
      }
    }
  }

  // Patterns that hold beyond the period

  void _patterns() {
    final trend = Trend.of(scorers, today);
    final direction = trend.direction;
    if (direction == TrendDirection.up || direction == TrendDirection.down) {
      final first = trend.weeks.indexWhere((week) => week.value != null);
      final last = trend.weeks.lastIndexWhere((week) => week.value != null);
      add(
        direction == TrendDirection.up ? FactKind.trendUp : FactKind.trendDown,
        0.55 + trend.change!.abs() * 0.5,
        values: <String, FactValue>{
          'weeks': count(last - first + 1),
          'points': count(percent(trend.change!.abs())),
        },
        days: DateSpan(trend.weeks[first].week.first, trend.weeks[last].week.last).days,
      );
    }

    final known = PersonalRecords.spanOf(histories, span.last);
    WeekdayFinding? strongest;
    if (known != null && known.length >= 56) {
      final from = today.addDays(-WeekdayProfile.windowDays);
      final profile = WeekdayProfile.ofAdherence(
        scorers,
        DateSpan(known.first.isAfter(from) ? known.first : from, span.last),
      );
      strongest = profile.strongest;
      for (final (finding, kind) in <(WeekdayFinding?, FactKind)>[
        (profile.strongest, FactKind.weekdayStrong),
        (profile.weakest, FactKind.weekdayWeak),
      ]) {
        if (finding == null) continue;
        add(
          kind,
          0.5 + (finding.mean - finding.rest).abs() * 0.5,
          values: <String, FactValue>{
            'weekday': WeekdayValue(finding.weekday),
            'percent': count(percent(finding.mean)),
            'rest': count(percent(finding.rest)),
          },
          days: profile.buckets.firstWhere((b) => b.weekday == finding.weekday).values.keys,
        );
      }
      if (profile.weakest case final weakest?) {
        add(
          FactKind.guardWeekday,
          0.5,
          values: <String, FactValue>{'weekday': WeekdayValue(weakest.weekday)},
        );
      }
    }

    final recent = DateSpan(today.addDays(-HourProfile.windowDays), span.last);
    final peaks = <String, HourWindow>{};
    for (final h in histories) {
      if (h.type != FieldType.timeRange || now.trackers[h.id]!.entryCount == 0) continue;
      final peak = HourProfile.of(<TrackerHistory>[h], recent, rule).peak;
      if (peak == null || percent(peak.share) <= 50) continue;
      peaks[h.id] = peak;
      add(
        FactKind.hourPeak,
        0.35 + peak.share * 0.2,
        values: <String, FactValue>{
          'name': NameValue(h.tracker.name),
          ..._window(peak),
          'share': count(percent(peak.share)),
        },
        trackerId: h.id,
        days: h.loggedDays(span.last).where(recent.contains),
      );
    }

    final byId = <String, TrackerHistory>{for (final h in histories) h.id: h};
    for (final relation in Relations.find(histories, today).take(3)) {
      final other = byId[relation.secondId]!;
      final high = _relationAmount(other, relation.split.high);
      final low = _relationAmount(other, relation.split.low);
      final first = byId[relation.firstId]!;
      // Figures that read the same would make the sentence say nothing.
      final reads = ReportLanguage.en;
      if (reads.value(high, kind: kind) == reads.value(low, kind: kind)) continue;
      add(
        relation.lag == RelationLag.sameDay ? FactKind.relationSame : FactKind.relationNext,
        0.45 + relation.coefficient.abs() * 0.5,
        values: <String, FactValue>{
          'when': DaysWithValue(first.tracker.name, first.measure),
          'other': NameValue(other.tracker.name),
          'high': high,
          'low': low,
          'strength': StrengthValue(relation.strength),
        },
        trackerId: first.id,
        otherId: other.id,
        days: relation.split.highDays,
      );
    }

    for (final h in histories) {
      if (!_growsTowardsGoal(h)) continue;
      final recovery = RunHistory.of(h.scorer, today).recovery;
      if (recovery == null || recovery.misses < 4 || recovery.share < 0.6) continue;
      add(
        FactKind.recoveryHabit,
        0.3 + recovery.share * 0.2,
        values: <String, FactValue>{
          'name': NameValue(h.tracker.name),
          'misses': count(recovery.misses),
          'returns': count(recovery.atNextChance),
        },
        trackerId: h.id,
      );
    }

    final work = TaskInsight.of(
      tasks,
      sessions,
      DateSpan(today.addDays(-90), span.last),
      now: moment,
      rule: rule,
    )!;
    final accuracy = work.accuracy;
    if (accuracy != null && accuracy.taskCount >= 5) {
      final off = percent((accuracy.ratio - 1).abs());
      if (off >= 20) {
        final isLong = accuracy.ratio > 1;
        add(
          isLong ? FactKind.estimatesLong : FactKind.estimatesShort,
          0.5 + math.min(off / 200, 0.3),
          values: <String, FactValue>{'percent': count(off), 'count': count(accuracy.taskCount)},
          tasks: work.estimated.map((e) => e.task),
        );
        if (isLong) {
          add(
            FactKind.padEstimates,
            0.6,
            values: <String, FactValue>{
              // To the next five minutes.
              'time': AmountValue((accuracy.ratio * 12).ceil() * 300, AmountKind.time),
            },
            tasks: work.estimated.map((e) => e.task),
          );
        }
      }
    }
    _suggestForGoals(strongest, peaks);
  }

  static Map<String, FactValue> _window(HourWindow window) => <String, FactValue>{
    'from': AmountValue(window.from * 60, AmountKind.hour),
    'to': AmountValue(window.to * 60, AmountKind.hour),
  };

  AmountValue _relationAmount(TrackerHistory history, double value) =>
      history.measure == MeasureKind.done
      ? AmountValue(value, AmountKind.share)
      : _amount(history, value);

  // Suggestions

  void _suggestForGoals(WeekdayFinding? strongest, Map<String, HourWindow> peaks) {
    for (final h in slipping.toSet()) {
      final name = NameValue(h.tracker.name);
      if (_gentlerGoal(h) case (final typical, final goal, final target)?) {
        add(
          FactKind.smallerGoal,
          0.7,
          values: <String, FactValue>{
            'name': name,
            'typical': _amount(h, typical),
            'goal': _amount(h, goal),
            'target': _amount(h, target),
          },
          trackerId: h.id,
        );
      }
      if (peaks[h.id] case final peak?) {
        add(
          FactKind.useHours,
          0.6,
          values: <String, FactValue>{'name': name, ..._window(peak)},
          trackerId: h.id,
        );
      }
      if (strongest != null && h.tracker.schedule?.type == ScheduleType.timesPerWeek) {
        add(
          FactKind.tryWeekday,
          0.6,
          values: <String, FactValue>{'name': name, 'weekday': WeekdayValue(strongest.weekday)},
          trackerId: h.id,
        );
      }
      add(FactKind.setTime, 0.45, values: <String, FactValue>{'name': name}, trackerId: h.id);
    }
    for (final fact in facts.where((fact) => fact.kind == FactKind.limitOver).toList()) {
      // A clock time that has passed is not something to stop in time.
      if (histories.firstWhere((h) => h.id == fact.trackerId).measure != MeasureKind.sum) continue;
      add(
        FactKind.watchLimit,
        0.55,
        values: <String, FactValue>{'name': fact.values['name']!},
        trackerId: fact.trackerId,
      );
    }
  }

  /// The usual day, the goal, and a goal between them, when the usual day of
  /// the last four weeks stays far below the goal.
  (double, double, double)? _gentlerGoal(TrackerHistory h) {
    final goal = _goalOf(h);
    if (h.measure != MeasureKind.sum || goal?.type != GoalType.atLeast) return null;
    // The goal may have been changed since; then it is not this one's to lower.
    if (h.tracker.goal != goal) return null;
    final totals = h.totals(today.addDays(-28), span.last).values.toList();
    if (totals.length < 8) return null;
    final typical = medianOf(totals);
    final full = goal!.lower!;
    if (typical <= 0 || typical > full * 0.7) return null;
    final step = h.type!.isTimed ? 300.0 : _niceStep(full);
    final target = (typical * 1.1 / step).ceil() * step;
    // Three figures that differ also when they are rounded for reading.
    final rounded = h.type!.isTimed ? (typical / 60).round() * 60.0 : typical;
    return target > rounded && target < full ? (typical, full, target) : null;
  }

  /// About a fortieth of [goal], as 1, 2 or 5 of some power of ten.
  static double _niceStep(double goal) {
    if (goal <= 10) return 1;
    final raw = goal / 40;
    final power = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final step = raw / power <= 2
        ? 2 * power
        : raw / power <= 5
        ? 5 * power
        : 10 * power;
    return math.max(step, 1);
  }

  // Endings

  void _endings() {
    if (activeDays < (kind == ReportKind.week ? 3 : 7)) {
      add(FactKind.logMore, 0.9, values: <String, FactValue>{'days': count(activeDays)});
    }
    final hasSlip = facts.any((fact) => fact.kind.role == ReportRole.slip);
    final isFirst = facts.any((fact) => fact.kind == FactKind.openFirst);
    if (!hasSlip && !isFirst && (now.adherence ?? 0) >= 0.8) add(FactKind.keep, 0.4);
    final next = ReportFacts.spanOf(kind, today);
    final ahead = <Task>[
      for (final task in tasks)
        if (task.deadline != null && next.contains(task.deadline!.date))
          if (task.completion == null || task.completion!.at.isAfter(moment))
            if (task.createdAt.isBefore(moment)) task,
    ];
    if (ahead.isNotEmpty) {
      add(
        FactKind.closeDeadlines,
        0.6,
        values: <String, FactValue>{'ahead': count(ahead.length)},
        tasks: ahead,
      );
    }
    if (isFirst && !facts.any((fact) => fact.kind.role == ReportRole.pattern)) {
      add(FactKind.closeFirst, 0.7);
    }
    add(FactKind.closePlain, 0.3);
  }
}
