import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/time/logical_day.dart';
import '../../../domain/models/models.dart';
import 'editor_draft.dart';

/// Puts the values of the editor into words, in the language of the screen.
class EditorText {
  /// Reads the language and the clock format from [context].
  EditorText.of(BuildContext context)
    : l10n = context.l10n,
      _use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);

  /// The strings.
  final AppLocalizations l10n;

  final bool _use24Hour;

  // Wording.

  /// `1 hour and 30 minutes`, with the plural forms of the language.
  String duration(double seconds) {
    final minutes = seconds ~/ 60;
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return l10n.editorMinutes(m);
    if (m == 0) return l10n.editorHours(h);
    return l10n.editorPairJoin(l10n.editorHours(h), l10n.editorMinutes(m));
  }

  /// `120 g`. A Latin unit keeps its place after the figure in Arabic too.
  String amount(double value, String? unit) {
    final figure = AppFormat.number(value);
    final text = (unit ?? '').trim();
    if (text.isEmpty) return figure;
    final joined = '$figure $text';
    return directionOfText(text) == TextDirection.rtl ? joined : AppFormat.ltr(joined);
  }

  /// `7:00 AM`, or `07:00` where the device uses 24 hours.
  String clock(double minutes) => AppFormat.clock(
    minutes ~/ 60 % 24,
    minutes.toInt() % 60,
    use24Hour: _use24Hour,
    am: l10n.timeAm,
    pm: l10n.timePm,
  );

  /// A goal value of [field] in a row.
  String goalValue(FieldDefinition field, double value) => switch (field.type) {
    FieldType.duration ||
    FieldType.timeRange => l10n.durationShort(Duration(seconds: value.round())),
    FieldType.timeOfDay => clock(value),
    _ => amount(value, field.unit),
  };

  /// `Sunday, Tuesday and Thursday`.
  String list(List<String> items) {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.single;
    final head = items.sublist(0, items.length - 1).reduce(l10n.editorListMiddle);
    return l10n.editorPairJoin(head, items.last);
  }

  /// The type of [field] and the setting that matters: `Number, km`.
  String fieldSummary(FieldDefinition field) {
    final type = l10n.editorFieldType(field.type.name);
    final detail = switch (field.type) {
      FieldType.number => (field.unit ?? '').trim(),
      FieldType.rating => l10n.editorRatingRange(field.ratingMax),
      FieldType.singleSelect || FieldType.multiSelect => <String>[
        for (final option in field.options)
          if (option.label.trim().isNotEmpty) option.label.trim(),
      ].fold('', (all, label) => all.isEmpty ? label : l10n.editorListSeparator(all, label)),
      _ => '',
    };
    return detail.isEmpty ? type : l10n.editorListSeparator(type, detail);
  }

  // Dates. Digits stay Western whatever the locale data says.

  DateFormat _format(DateFormat format) => format..useNativeDigits = false;

  static DateTime _noon(LogicalDate date) => DateTime(date.year, date.month, date.day, 12);

  /// `Monday 28 December`.
  String dayAndDate(LogicalDate date) =>
      '${_format(DateFormat.EEEE(l10n.localeName)).format(_noon(date))} ${this.date(date)}';

  /// `28 December`.
  String date(LogicalDate date) =>
      _format(DateFormat('d MMMM', l10n.localeName)).format(_noon(date));

  /// The name of a weekday, Monday being 1.
  String weekday(int weekday) =>
      DateFormat.EEEE(l10n.localeName).dateSymbols.STANDALONEWEEKDAYS[weekday % 7];

  /// The one-letter name of a weekday.
  String weekdayLetter(int weekday) =>
      DateFormat.EEEE(l10n.localeName).dateSymbols.STANDALONENARROWWEEKDAYS[weekday % 7];

  // Previews.

  /// What the goal of [draft] means, in plain words; `null` while a value is
  /// missing or wrong.
  String? goal(EditorDraft draft) {
    final field = draft.primary;
    if (field == null) return null;
    if (field.type == FieldType.yesNo) return l10n.editorGoalPreviewDone;
    if (!field.type.isMeasurable) return l10n.editorGoalPreviewUnmeasured;
    final goal = draft.goal.build();
    if (draft.goal.type == GoalType.none) return l10n.editorGoalPreviewNone;
    if (!goal.isSet || !goal.isValidFor(field.type)) return null;
    return switch (field.type) {
      FieldType.rating => _ratingGoal(goal, field.ratingMax),
      FieldType.timeOfDay => _timeGoal(goal),
      _ => _totalGoal(goal, field),
    };
  }

  String _ratingGoal(Goal goal, int max) {
    final outOf = '$max';
    String figure(double? v) => AppFormat.number(v!);
    return switch (goal.type) {
      GoalType.atLeast => l10n.editorGoalPreviewRatingAtLeast(figure(goal.lower), outOf),
      GoalType.atMost => l10n.editorGoalPreviewRatingAtMost(figure(goal.upper), outOf),
      _ => l10n.editorGoalPreviewRatingBetween(figure(goal.lower), figure(goal.upper), outOf),
    };
  }

  String _timeGoal(Goal goal) => switch (goal.type) {
    GoalType.atLeast => l10n.editorGoalPreviewTimeAfter(clock(goal.lower!)),
    GoalType.atMost => l10n.editorGoalPreviewTimeBefore(clock(goal.upper!)),
    _ => l10n.editorGoalPreviewTimeBetween(clock(goal.lower!), clock(goal.upper!)),
  };

  String? _totalGoal(Goal goal, FieldDefinition field) {
    final timed = field.type.isTimed;
    String words(double v) => timed ? duration(v) : amount(v, field.unit);
    String percent(double score) => AppFormat.ltr('${AppFormat.percent(score)}%');
    switch (goal.type) {
      case GoalType.none:
        return null;
      case GoalType.atLeast:
        final target = goal.lower!;
        if (target <= 0) return null;
        final main = l10n.editorGoalPreviewAtLeast(words(target));
        final part = _half(target, timed: timed);
        if (part <= 0) return main;
        return '$main ${l10n.editorGoalPreviewAtLeastPart(words(part), percent(part / target))}';
      case GoalType.atMost:
        final limit = goal.upper!;
        if (limit <= 0) {
          return '${l10n.editorGoalPreviewZero(percent(0))} ${l10n.editorGoalPreviewLogZero}';
        }
        return '${l10n.editorGoalPreviewAtMost(words(limit))} '
            '${l10n.editorGoalPreviewAtMostPart(words(limit * 2), percent(0.5))} '
            '${l10n.editorGoalPreviewLogZero}';
      case GoalType.between:
        if (goal.upper! <= 0) return null;
        return l10n.editorGoalPreviewBetween(words(goal.lower!), words(goal.upper!));
    }
  }

  /// About half of [target], as an amount someone would log: whole minutes,
  /// and whole numbers for a whole goal.
  static double _half(double target, {required bool timed}) {
    if (timed) return (target / 120).floor() * 60.0;
    final half = target / 2;
    return target == target.roundToDouble() ? half.floorToDouble() : half;
  }

  /// What the schedule of [draft] means; `null` while no day is chosen.
  String? schedule(EditorDraft draft, LogicalDate today) {
    final schedule = draft.schedule;
    switch (schedule.type) {
      case ScheduleType.daily:
        return l10n.editorSchedulePreviewDaily;
      case ScheduleType.weekdays:
        if (schedule.weekdays.isEmpty) return null;
        return l10n.editorSchedulePreviewWeekdays(
          schedule.weekdays.length,
          list(<String>[
            for (final day in weekDaysInOrder)
              if (schedule.weekdays.contains(day)) weekday(day),
          ]),
        );
      case ScheduleType.timesPerWeek:
        return l10n.editorSchedulePreviewWeekly(schedule.times);
      case ScheduleType.everyNDays:
        final built = schedule.build();
        final dates = <String>[];
        var day = schedule.anchor.isBefore(today) ? today : schedule.anchor;
        while (dates.length < 3) {
          if (built.includes(day)) dates.add(date(day));
          day = day.next;
        }
        return l10n.editorSchedulePreviewInterval(list(dates));
    }
  }
}

/// The weekdays from the first day of the week, Monday being 1.
final List<int> weekDaysInOrder = List<int>.generate(7, (i) => (kWeekStart - 1 + i) % 7 + 1);
