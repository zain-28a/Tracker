import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../domain/models/models.dart';
import 'today_snapshot.dart';

/// The texts and figures of one row.
class RowReading {
  /// Creates a reading.
  const RowReading({this.note, this.amount, this.figure, this.unit, this.text, this.progress});

  /// The muted second line: a limit, the week, or a state.
  final String? note;

  /// The day's total, which drives the direction the figure rolls in.
  final double? amount;

  /// The total against its goal in digits, such as `90 / 120`.
  final String? figure;

  /// The unit after [figure], in the user's words.
  final String? unit;

  /// A value that is not a figure: a time of day or a chosen option.
  final String? text;

  /// How full the track is, 0 to 1; `null` for no track.
  final double? progress;
}

/// Writes the values of the Today screen in the current language.
class TodayFormat {
  /// Reads the language and the clock style from [context].
  TodayFormat(BuildContext context)
    : _l10n = context.l10n,
      _locale = Localizations.localeOf(context).languageCode,
      _use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);

  final AppLocalizations _l10n;
  final String _locale;
  final bool _use24Hour;

  /// What the hero shows when nothing was scheduled.
  static const String noValue = '–';

  /// A day by name: "Monday, December 28". The digits stay Western.
  String day(LogicalDate date) {
    final at = DateTime(date.year, date.month, date.day);
    return _l10n.todayDayLabel(
      DateFormat.EEEE(_locale).format(at),
      '${date.day}',
      DateFormat.MMMM(_locale).format(at),
    );
  }

  /// A day of the week in one letter.
  String weekday(LogicalDate date) =>
      DateFormat('EEEEE', _locale).format(DateTime(date.year, date.month, date.day));

  /// The change from yesterday, in whole percentage points as shown.
  String delta(int points) {
    if (points == 0) return _l10n.todaySameAsYesterday;
    final sign = points > 0 ? '+' : '−';
    // The web renderer ignores the isolate alone and draws "6+" in Arabic; a
    // left-to-right mark on each side holds the sign in front everywhere.
    return _l10n.todayDelta(AppFormat.ltr('\u200E$sign${points.abs()}\u200E'));
  }

  String _clock(int minutes) => AppFormat.clock(
    minutes ~/ 60 % 24,
    minutes % 60,
    use24Hour: _use24Hour,
    am: _l10n.timeAm,
    pm: _l10n.timePm,
  );

  static String _hours(double seconds) =>
      AppFormat.hoursMinutes(Duration(seconds: seconds.round()));

  /// What the row of [item] says.
  RowReading row(TodayItem item) {
    final field = item.tracker.primaryField;
    final config = item.result.config;
    final goal = config?.goal ?? item.tracker.goal;
    final state = _state(item);
    if (field == null) return RowReading(note: state);
    return switch (field.type) {
      FieldType.yesNo => RowReading(note: state),
      FieldType.duration || FieldType.timeRange => _measured(item, goal, state, _hours, null),
      FieldType.number => _measured(
        item,
        goal,
        state,
        AppFormat.number,
        config?.unit ?? field.unit,
      ),
      FieldType.rating => _rating(item, goal, state, field),
      FieldType.timeOfDay => _timeOfDay(item, goal, state, config?.dayStartHour ?? 5),
      FieldType.singleSelect ||
      FieldType.multiSelect ||
      FieldType.text => RowReading(note: state, text: _choice(item, field)),
    };
  }

  /// A state of the day that comes before anything about the goal.
  String? _state(TodayItem item) {
    if (item.isSkipped) return _l10n.todaySkipped;
    if (item.timer case final timer?) {
      return timer.isRunning ? _l10n.todayTimerRunning : _l10n.todayTimerPaused;
    }
    if (item.week case final week? when week.target > 0) {
      return _l10n.todayWeekProgress('${week.done}', '${week.target}');
    }
    return null;
  }

  RowReading _measured(
    TodayItem item,
    Goal goal,
    String? state,
    String Function(double) write,
    String? unit,
  ) {
    final total = item.result.total;
    final suffix = unit == null || unit.trim().isEmpty ? null : unit.trim();
    String withUnit(double value) {
      final digits = AppFormat.ltr(write(value));
      return suffix == null ? digits : '$digits $suffix';
    }

    // Hours and minutes would show a session under a minute as nothing at all.
    final isTime = item.tracker.primaryField!.type.isTimed;
    if (isTime && total != null && total > 0 && total < 60) {
      return RowReading(
        note:
            state ??
            switch (goal.type) {
              GoalType.none => null,
              GoalType.atLeast => _l10n.todayAtLeast(withUnit(goal.lower!)),
              GoalType.atMost => _l10n.todayLimit(withUnit(goal.upper!)),
              GoalType.between => _l10n.todayBetween(
                AppFormat.ltr(write(goal.lower!)),
                withUnit(goal.upper!),
              ),
            },
        amount: total,
        figure: '${total.round()}',
        unit: _l10n.unitSecondShort,
        progress: switch (goal.type) {
          GoalType.none => null,
          GoalType.atMost => goal.upper! <= 0 ? 1 : total / goal.upper!,
          _ => item.result.rawScore ?? 0,
        },
      );
    }

    switch (goal.type) {
      case GoalType.none:
        return RowReading(
          note: state,
          amount: total,
          figure: total == null ? null : write(total),
          unit: suffix,
        );
      case GoalType.atLeast:
        return RowReading(
          note: state,
          amount: total ?? 0,
          figure: '${write(total ?? 0)} / ${write(goal.lower!)}',
          unit: suffix,
          progress: item.result.rawScore ?? 0,
        );
      case GoalType.atMost:
        final limit = goal.upper!;
        return RowReading(
          note: state ?? _l10n.todayLimit(withUnit(limit)),
          amount: total,
          figure: total == null ? null : write(total),
          unit: suffix,
          // How much of the allowance is used.
          progress: total == null ? 0 : (limit <= 0 ? (total > 0 ? 1 : 0) : total / limit),
        );
      case GoalType.between:
        final from = goal.lower!;
        return RowReading(
          note: state ?? _l10n.todayBetween(AppFormat.ltr(write(from)), withUnit(goal.upper!)),
          amount: total,
          figure: total == null ? null : write(total),
          unit: suffix,
          progress: item.result.rawScore ?? 0,
        );
    }
  }

  RowReading _rating(TodayItem item, Goal goal, String? state, FieldDefinition field) {
    final total = item.result.total;
    String write(double value) => AppFormat.number(value, maxDecimals: 1);
    return RowReading(
      note:
          state ??
          switch (goal.type) {
            GoalType.none => null,
            GoalType.atLeast => _l10n.todayAtLeast(write(goal.lower!)),
            GoalType.atMost => _l10n.todayLimit(write(goal.upper!)),
            GoalType.between => _l10n.todayBetween(write(goal.lower!), write(goal.upper!)),
          },
      amount: total,
      figure: total == null ? null : '${write(total)} / ${field.ratingMax}',
      progress: goal.isSet && goal.type != GoalType.atMost ? item.result.rawScore ?? 0 : null,
    );
  }

  RowReading _timeOfDay(TodayItem item, Goal goal, String? state, int dayStartHour) {
    final total = item.result.total;
    String wall(double minutes) => _clock(minutes.round() % 1440);
    return RowReading(
      note:
          state ??
          switch (goal.type) {
            GoalType.none => null,
            GoalType.atLeast => _l10n.todayFrom(wall(goal.lower!)),
            GoalType.atMost => _l10n.todayUntil(wall(goal.upper!)),
            GoalType.between => _l10n.todayBetween(wall(goal.lower!), wall(goal.upper!)),
          },
      // Totals count from the start of the logical day.
      text: total == null ? null : wall(total + dayStartHour * 60),
    );
  }

  String? _choice(TodayItem item, FieldDefinition field) {
    final entry = item.latest;
    if (entry == null) return null;
    final ids = switch (entry.values[field.id]) {
      SingleSelectValue(:final optionId) => <String>{optionId},
      MultiSelectValue(:final optionIds) => optionIds,
      _ => const <String>{},
    };
    final names = <String>[
      for (final option in field.options)
        if (ids.contains(option.id)) option.label,
    ];
    if (names.isEmpty) return _l10n.todayLogged;
    return names.join(_locale == 'ar' ? '، ' : ', ');
  }
}
