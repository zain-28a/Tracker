// People with trackers, habits, gaps and tasks, made from a seed, to try the
// reports on thousands of different records.
import 'dart:math';

import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/reports/reports.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:disciline/domain/insights/insights.dart';

class SimulatedUser {
  SimulatedUser(int seed, {bool arabic = false}) : _random = Random(seed) {
    // The last of the weeks ends on Saturday 26 December 2026.
    weeks = 1 + _random.nextInt(_random.nextBool() ? 4 : 26);
    start = LogicalDate(2026, 12, 27).addDays(-7 * weeks + _random.nextInt(4));
    final names = arabic ? _namesAr : _namesEn;
    final count = _random.nextInt(8);
    final order = List<int>.generate(names.length, (i) => i)..shuffle(_random);
    for (final i in order.take(count)) {
      _addTracker(i, names[i], arabic);
    }
    _addTasks(arabic);
  }

  final Random _random;
  late final int weeks;
  late final LogicalDate start;
  final LogicalDate end = LogicalDate(2026, 12, 26);
  final List<Tracker> trackers = <Tracker>[];
  final List<Entry> entries = <Entry>[];
  final List<Task> tasks = <Task>[];
  final List<TaskSession> sessions = <TaskSession>[];
  static const LogicalDay rule = LogicalDay();
  int _id = 0;

  static const List<String> _namesEn = <String>[
    'Reading', 'Phone', 'Water', 'Running', 'Mood', 'Study, physics', 'Wake up', 'Meditation', //
    'Protein', 'Piano',
  ];
  static const List<String> _namesAr = <String>[
    'القراءة', 'الهاتف', 'الماء', 'الركض', 'المزاج', 'دراسة الفيزياء', 'الاستيقاظ', 'التأمل', //
    'البروتين', 'البيانو',
  ];

  void _addTracker(int kind, String name, bool arabic) {
    final (FieldDefinition field, Goal goal) = switch (kind) {
      0 => (const FieldDefinition.duration(id: 'f', name: 'v'), const Goal.atLeast(2700)),
      1 => (const FieldDefinition.duration(id: 'f', name: 'v'), const Goal.atMost(7200)),
      2 => (
        FieldDefinition.number(id: 'f', name: 'v', unit: arabic ? 'كوب' : 'cups'),
        const Goal.atLeast(8),
      ),
      3 => (const FieldDefinition.duration(id: 'f', name: 'v'), const Goal.atLeast(1800)),
      4 => (const FieldDefinition.rating(id: 'f', name: 'v'), const Goal.none()),
      5 => (const FieldDefinition.timeRange(id: 'f', name: 'v'), const Goal.atLeast(10800)),
      6 => (const FieldDefinition.timeOfDay(id: 'f', name: 'v'), const Goal.atMost(420)),
      7 => (const FieldDefinition.yesNo(id: 'f', name: 'v'), const Goal.none()),
      8 => (
        FieldDefinition.number(id: 'f', name: 'v', unit: arabic ? 'غ' : 'g'),
        _random.nextInt(3) == 0 ? const Goal.none() : const Goal.atLeast(120),
      ),
      _ => (const FieldDefinition.timeRange(id: 'f', name: 'v'), const Goal.none()),
    };
    final schedule = switch (_random.nextInt(4)) {
      0 => Schedule.timesPerWeek(2 + _random.nextInt(4)),
      1 => const Schedule.weekdays(<int>{1, 2, 3, 4, 7}),
      _ => null,
    };
    final at = DateTime.utc(start.year, start.month, start.day, 6);
    var tracker = Tracker(
      id: 't$kind',
      name: name,
      icon: '',
      color: 0xFF7C9EFF,
      fields: <FieldDefinition>[field],
      primaryFieldId: 'f',
      goal: goal,
      schedule: schedule,
      createdAt: at,
      updatedAt: at,
    );
    tracker = tracker.copyWith(
      history: <ConfigRevision>[
        ConfigRevision(effectiveFrom: start, config: tracker.currentConfig(dayStartHour: 5)),
      ],
    );
    trackers.add(tracker);

    var will = 0.2 + _random.nextDouble() * 0.85;
    final weakDay = 1 + _random.nextInt(7);
    final hour = 7 + _random.nextInt(13);
    for (var day = start; !day.isAfter(end); day = day.next) {
      if (day.weekday == DateTime.sunday) {
        will = (will + (_random.nextDouble() - 0.5) * 0.5).clamp(0.0, 1.05);
      }
      final drive = day.weekday == weakDay ? will * 0.3 : will;
      if (_random.nextDouble() > drive + 0.1) continue;
      if (_random.nextInt(60) == 0) {
        entries.add(_entry(tracker, day, null));
        continue;
      }
      final size = 0.3 + drive * 0.6 + _random.nextDouble() * 0.7;
      final value = switch (kind) {
        0 => DurationValue(Duration(minutes: (45 * size).round())),
        1 => DurationValue(Duration(minutes: (100 * (2 - size)).round())),
        2 => NumberValue((8 * size).roundToDouble()),
        3 => DurationValue(Duration(minutes: (30 * size).round())),
        4 => RatingValue((1 + size * 3).round().clamp(1, 5)),
        6 => TimeOfDayValue((360 + (1.7 - size) * 90).round()),
        7 => const YesNoValue(true),
        8 => NumberValue((120 * size * 2).round() / 2),
        _ => _range(day, hour, size),
      };
      entries.add(_entry(tracker, day, value));
    }
  }

  TimeRangeValue _range(LogicalDate day, int hour, double size) {
    final from = DateTime(day.year, day.month, day.day, hour, _random.nextInt(60));
    return TimeRangeValue(
      start: from,
      end: from.add(Duration(minutes: (190 * size).round())),
    );
  }

  Entry _entry(Tracker tracker, LogicalDate day, FieldValue? value) {
    final at = DateTime(day.year, day.month, day.day, 8 + _random.nextInt(14)).toUtc();
    return Entry(
      id: 'e${++_id}',
      trackerId: tracker.id,
      kind: value == null ? EntryKind.skip : EntryKind.log,
      day: day,
      loggedAt: at,
      values: <String, FieldValue>{'f': ?value},
      snapshot: value == null ? null : tracker.currentConfig(dayStartHour: 5),
      createdAt: at,
      updatedAt: at,
    );
  }

  void _addTasks(bool arabic) {
    final perWeek = _random.nextInt(3) == 0 ? 0 : _random.nextInt(14);
    final finishing = _random.nextDouble();
    for (var week = 0; week < weeks; week++) {
      for (var i = 0; i < perWeek; i++) {
        final day = start.addDays(week * 7 + _random.nextInt(7));
        if (day.isAfter(end)) continue;
        final id = 'k${++_id}';
        final made = DateTime(day.year, day.month, day.day, 7).toUtc();
        final late = _random.nextDouble() > finishing;
        final done = !late || _random.nextBool();
        final doneOn = day.addDays(late ? 1 + _random.nextInt(4) : 0);
        final doneAt = DateTime(doneOn.year, doneOn.month, doneOn.day, 18).toUtc();
        final timed = _random.nextInt(3) == 0;
        tasks.add(
          Task(
            id: id,
            title: arabic ? 'مهمة $_id' : 'Task $_id',
            workDate: TaskDate(day),
            deadline: _random.nextInt(5) == 0 ? TaskDate(day.addDays(_random.nextInt(3))) : null,
            estimate: timed ? const Duration(minutes: 60) : null,
            completion: done ? TaskCompletion(at: doneAt, day: doneOn) : null,
            createdAt: made,
            updatedAt: made,
          ),
        );
        if (timed && done) {
          final length = Duration(minutes: 30 + _random.nextInt(90));
          sessions.add(
            TaskSession(
              id: 's$id',
              taskId: id,
              day: doneOn,
              startedAt: doneAt.subtract(length),
              endedAt: doneAt,
              elapsed: length,
              createdAt: made,
              updatedAt: made,
            ),
          );
        }
      }
    }
  }

  ReportFacts? facts(ReportKind kind, LogicalDate date) => ReportFacts.gather(
    kind: kind,
    span: ReportFacts.spanOf(kind, date),
    trackers: trackers,
    entries: entries,
    tasks: tasks,
    sessions: sessions,
    rule: rule,
  );

  /// The reports of the last [count] weeks in order, each knowing the ones
  /// before it, as the app writes them.
  List<(ReportFacts, ReportPlan)> weekly({int count = 5}) => reports(ReportKind.week, <LogicalDate>[
    for (var i = count - 1; i >= 0; i--)
      if (!end.addDays(-7 * i).isBefore(start)) end.addDays(-7 * i),
  ]);

  List<(ReportFacts, ReportPlan)> reports(ReportKind kind, List<LogicalDate> dates) {
    final written = <(ReportFacts, ReportPlan)>[];
    for (final date in dates) {
      final facts = this.facts(kind, date);
      if (facts == null) continue;
      final memory = ReportMemory(<Set<String>>[
        for (final (_, plan) in written.reversed.take(4)) plan.marks,
      ]);
      written.add((facts, ReportPlanner.plan(facts, memory)));
    }
    return written;
  }

  TrackerHistory historyOf(String id, LogicalDate until) => TrackerHistory(
    tracker: trackers.firstWhere((t) => t.id == id),
    entries: entries.where((e) => !e.day.isAfter(until)),
  );
}
