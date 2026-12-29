import '../../core/time/logical_day.dart';
import '../../domain/agenda/appointment_details.dart';
import '../../domain/agenda/appointment_time.dart';
import '../../domain/agenda/wall_date_time.dart';
import '../../domain/quick_add/quick_add_parser.dart';
import '../../domain/tasks/tasks.dart';

/// What a line is added as.
enum QuickAddKind {
  /// A task.
  task,

  /// An appointment.
  appointment,
}

/// The moments of a line whose half of the day may be a guess.
enum QuickAddHalf {
  /// When it begins.
  start,

  /// When it must be done.
  deadline,
}

/// One typed line, what was understood in it, and what the user said about
/// it: which words to leave alone, and am or pm where that was a guess.
class QuickAddDraft {
  QuickAddDraft._({
    required this.kind,
    required this.result,
    required this.start,
    required this.deadline,
    required this.taskRule,
    required this.calendarRule,
  });

  /// Reads [input] as typed at [now].
  ///
  /// [dismissed] holds the keys of the tokens the user turned back into text,
  /// [otherHalf] the moments whose assumed half of the day they switched.
  factory QuickAddDraft.read(
    String input, {
    required QuickAddKind kind,
    required DateTime now,
    required LogicalDay rule,
    Set<String> dismissed = const <String>{},
    Set<QuickAddHalf> otherHalf = const <QuickAddHalf>{},
  }) {
    final parser = QuickAddParser(dayStartHour: rule.startHour);
    var left = dismissed;
    var result = parser.parse(input, now: now, dismissed: left);
    if (kind == QuickAddKind.appointment) {
      // An appointment has no deadline, tags or priority: those words stay in
      // its title rather than being lost.
      while (true) {
        final foreign = <String>{
          for (final token in result.tokens)
            if (_taskOnly.contains(token.kind)) token.dismissalKey,
        };
        if (left.containsAll(foreign)) break;
        left = <String>{...left, ...foreign};
        result = parser.parse(input, now: now, dismissed: left);
      }
    }

    var start = result.start;
    var taskRule = result.recurrence;
    final calendarRule = result.calendarRecurrence;
    if (start != null && start.isHalfOfDayAssumed && otherHalf.contains(QuickAddHalf.start)) {
      start = _switched(start, now: now, rule: rule, repeats: calendarRule);
      final instant = start.instant!;
      // The rule in logical days follows the hour over the start of the day.
      taskRule = calendarRule?.shiftedDays(
        start.date.differenceInDays(LogicalDate(instant.year, instant.month, instant.day)),
      );
    }
    var deadline = result.deadline;
    if (deadline != null &&
        deadline.isHalfOfDayAssumed &&
        otherHalf.contains(QuickAddHalf.deadline)) {
      deadline = _switched(deadline, now: now, rule: rule);
    }
    return QuickAddDraft._(
      kind: kind,
      result: result,
      start: start,
      deadline: deadline,
      taskRule: taskRule,
      calendarRule: calendarRule,
    );
  }

  static const Set<QuickAddTokenKind> _taskOnly = <QuickAddTokenKind>{
    QuickAddTokenKind.deadline,
    QuickAddTokenKind.tag,
    QuickAddTokenKind.priority,
  };

  /// [moment] twelve hours away on the same date. Where no day was typed, or
  /// it repeats, a time that has gone by gives way to the next one.
  static QuickAddMoment _switched(
    QuickAddMoment moment, {
    required DateTime now,
    required LogicalDay rule,
    Recurrence? repeats,
  }) {
    final minute = (moment.minuteOfDay! + 12 * 60) % (24 * 60);
    final typed = moment.instant!;
    DateTime on(LogicalDate date) =>
        DateTime(date.year, date.month, date.day, minute ~/ 60, minute % 60);
    var date = LogicalDate(typed.year, typed.month, typed.day);
    if (repeats != null) {
      while (!on(date).isAfter(now)) {
        final next = repeats.next(date, date);
        if (next == null) break;
        date = next;
      }
    } else if (moment.isDateImplied) {
      date = LogicalDate(now.year, now.month, now.day);
      if (!on(date).isAfter(now)) date = date.next;
    }
    final instant = on(date);
    return QuickAddMoment(
      date: rule.dateOf(instant),
      minuteOfDay: minute,
      instant: instant,
      isHalfOfDayAssumed: true,
      isDateImplied: moment.isDateImplied,
    );
  }

  /// What it is added as.
  final QuickAddKind kind;

  /// What the parser found. Read the moments and rules from this draft, which
  /// has the user's corrections in them.
  final QuickAddResult result;

  /// When it begins.
  final QuickAddMoment? start;

  /// When it must be done; tasks only.
  final QuickAddMoment? deadline;

  /// How it repeats, in logical days from the date of [start].
  final Recurrence? taskRule;

  /// How it repeats, in calendar dates from the instant of [start].
  final Recurrence? calendarRule;

  /// The words left over: the title.
  String get title => result.title;

  /// Whether it can be added as it is: it has a title and, for an
  /// appointment, a day or a time.
  bool get isComplete => title.isNotEmpty && (kind == QuickAddKind.task || start != null);

  static TaskDate? _taskDate(QuickAddMoment? moment) => moment == null
      ? null
      // "Tomorrow morning" names no hour, so the task gets none.
      : TaskDate(moment.date, minutes: moment.isApproximate ? null : moment.minuteOfDay);

  /// The task, written into [blank].
  Task toTask(Task blank, {required LogicalDate today}) {
    final deadline = _taskDate(this.deadline);
    final rule = taskRule;
    return blank.copyWith(
      title: title,
      workDate: _taskDate(start) ?? (rule != null && deadline == null ? TaskDate(today) : null),
      deadline: deadline,
      estimate: result.duration,
      recurrence: rule,
      tags: result.tags,
      priority: switch (result.priority) {
        null => TaskPriority.none,
        QuickAddPriority.low => TaskPriority.low,
        QuickAddPriority.medium => TaskPriority.medium,
        QuickAddPriority.high => TaskPriority.high,
      },
    );
  }

  /// How long an appointment lasts when no length was typed.
  static const Duration usualLength = Duration(hours: 1);

  int get _minutes => (result.duration ?? usualLength).inMinutes;

  /// When the appointment is, or `null` while no day or time was typed.
  AppointmentTime? get appointmentTime {
    final start = this.start;
    if (start == null) return null;
    final instant = start.instant;
    if (instant == null) return AllDaySpan.on(start.date);
    return TimedSpan.lasting(WallDateTime.of(instant), _minutes);
  }

  /// The appointment in [color]. Without a day it begins at [fallback].
  AppointmentDetails toAppointment({required int color, required DateTime fallback}) =>
      AppointmentDetails(
        title: title,
        time: appointmentTime ?? TimedSpan.lasting(WallDateTime.of(fallback), _minutes),
        color: color,
      );
}
