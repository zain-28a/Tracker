import '../../core/time/logical_day.dart';
import '../recurrence/recurrence.dart';

/// What a recognised stretch of text sets.
enum QuickAddTokenKind {
  /// The day of the work.
  date,

  /// The time of day, alone or as a range.
  time,

  /// How long it takes.
  duration,

  /// When it must be done.
  deadline,

  /// How it repeats, or when the repetition ends.
  recurrence,

  /// A `#tag`.
  tag,

  /// How important it is.
  priority,
}

/// The priorities that can be typed. The names are the specification's, whose
/// extra "none" is a `null` here.
enum QuickAddPriority {
  /// Low.
  low,

  /// Medium.
  medium,

  /// High.
  high,
}

/// A part of the day, for phrases such as "tomorrow evening" that name no
/// hour. [hour] is the stand-in the parser proposes; the moment is then
/// marked approximate.
enum DayPart {
  /// «الفجر».
  dawn(5),

  /// "morning", «الصبح».
  morning(9),

  /// «الظهر».
  noon(12),

  /// "afternoon", «العصر».
  afternoon(15),

  /// "evening", «المسا».
  evening(18),

  /// "night", «بالليل».
  night(21);

  const DayPart(this.hour);

  /// The hour used when only the part of the day is known.
  final int hour;
}

/// A day, with or without a time on it.
class QuickAddMoment {
  /// Creates a moment.
  const QuickAddMoment({
    required this.date,
    this.minuteOfDay,
    this.instant,
    this.isApproximate = false,
    this.isHalfOfDayAssumed = false,
    this.isDateImplied = false,
  });

  /// The logical day it belongs to. "5 January 3am" belongs to the 4th when
  /// days start at 5.
  final LogicalDate date;

  /// Wall-clock minutes since midnight (0 to 1439), or `null` for no time.
  final int? minuteOfDay;

  /// The exact local time, or `null` when there is no time.
  final DateTime? instant;

  /// The time stands in for a part of the day ("tomorrow morning").
  final bool isApproximate;

  /// The hour was typed without am or pm and the parser chose; show the
  /// result clearly so that the user can correct it.
  final bool isHalfOfDayAssumed;

  /// No day was typed; [date] is the first on which the time is still ahead.
  final bool isDateImplied;

  @override
  bool operator ==(Object other) =>
      other is QuickAddMoment &&
      other.date == date &&
      other.minuteOfDay == minuteOfDay &&
      other.instant == instant &&
      other.isApproximate == isApproximate &&
      other.isHalfOfDayAssumed == isHalfOfDayAssumed &&
      other.isDateImplied == isDateImplied;

  @override
  int get hashCode =>
      Object.hash(date, minuteOfDay, instant, isApproximate, isHalfOfDayAssumed, isDateImplied);

  @override
  String toString() {
    final minute = minuteOfDay;
    if (minute == null) return '$date';
    String two(int n) => n.toString().padLeft(2, '0');
    return '$date ${two(minute ~/ 60)}:${two(minute % 60)}';
  }
}

/// One recognised stretch of the typed text.
sealed class QuickAddToken {
  const QuickAddToken({
    required this.start,
    required this.end,
    required this.text,
    required this.dismissalKey,
  });

  /// The first character, as an index into the typed string.
  final int start;

  /// One past the last character.
  final int end;

  /// The characters themselves, `input.substring(start, end)`.
  final String text;

  /// Identifies this reading of these words. Pass it to `parse` in
  /// `dismissed` and the words stay in the title. It does not depend on the
  /// position, so it survives further typing.
  final String dismissalKey;

  /// What the token sets.
  QuickAddTokenKind get kind;

  @override
  String toString() => '${kind.name}[$start, $end) "$text"';
}

/// The day of the work.
final class DateToken extends QuickAddToken {
  /// Creates the token.
  const DateToken({
    required super.start,
    required super.end,
    required super.text,
    required super.dismissalKey,
    required this.date,
    this.dayPart,
  });

  /// The date as named. The day it belongs to, once a time in the small
  /// hours is taken into account, is in the result's `start`.
  final LogicalDate date;

  /// The part of the day, when the phrase names one ("tomorrow evening").
  final DayPart? dayPart;

  @override
  QuickAddTokenKind get kind => QuickAddTokenKind.date;
}

/// A time of day.
final class TimeToken extends QuickAddToken {
  /// Creates the token.
  const TimeToken({
    required super.start,
    required super.end,
    required super.text,
    required super.dismissalKey,
    required this.minuteOfDay,
    this.endMinuteOfDay,
  });

  /// Minutes since midnight at the start.
  final int minuteOfDay;

  /// Minutes since midnight at the end of a range such as "5 to 6pm". Not
  /// after [minuteOfDay] when the range crosses midnight.
  final int? endMinuteOfDay;

  @override
  QuickAddTokenKind get kind => QuickAddTokenKind.time;
}

/// A length of time.
final class DurationToken extends QuickAddToken {
  /// Creates the token.
  const DurationToken({
    required super.start,
    required super.end,
    required super.text,
    required super.dismissalKey,
    required this.duration,
  });

  /// The length, from a minute to a day.
  final Duration duration;

  @override
  QuickAddTokenKind get kind => QuickAddTokenKind.duration;
}

/// A deadline.
final class DeadlineToken extends QuickAddToken {
  /// Creates the token.
  const DeadlineToken({
    required super.start,
    required super.end,
    required super.text,
    required super.dismissalKey,
    required this.moment,
    required this.isBefore,
  });

  /// The day named, with its time if there is one.
  final QuickAddMoment moment;

  /// Whether the wording was "before" rather than "by". [moment] is the day
  /// named in both cases.
  final bool isBefore;

  @override
  QuickAddTokenKind get kind => QuickAddTokenKind.deadline;
}

/// A repetition.
final class RecurrenceToken extends QuickAddToken {
  /// Creates the token.
  const RecurrenceToken({
    required super.start,
    required super.end,
    required super.text,
    required super.dismissalKey,
    required this.recurrence,
    this.dayPart,
  });

  /// The rule, with its end when that was typed as part of the phrase.
  final Recurrence recurrence;

  /// The part of the day in "every morning".
  final DayPart? dayPart;

  @override
  QuickAddTokenKind get kind => QuickAddTokenKind.recurrence;
}

/// The end of a repetition that was typed apart from it, as in "every day
/// gym until 1 March".
final class RecurrenceEndToken extends QuickAddToken {
  /// Creates the token.
  const RecurrenceEndToken({
    required super.start,
    required super.end,
    required super.text,
    required super.dismissalKey,
    required this.until,
  });

  /// The last day of the repetition.
  final LogicalDate until;

  @override
  QuickAddTokenKind get kind => QuickAddTokenKind.recurrence;
}

/// A tag.
final class TagToken extends QuickAddToken {
  /// Creates the token.
  const TagToken({
    required super.start,
    required super.end,
    required super.text,
    required super.dismissalKey,
    required this.tag,
  });

  /// The tag as typed, without the `#`.
  final String tag;

  @override
  QuickAddTokenKind get kind => QuickAddTokenKind.tag;
}

/// A priority.
final class PriorityToken extends QuickAddToken {
  /// Creates the token.
  const PriorityToken({
    required super.start,
    required super.end,
    required super.text,
    required super.dismissalKey,
    required this.priority,
  });

  /// The priority.
  final QuickAddPriority priority;

  @override
  QuickAddTokenKind get kind => QuickAddTokenKind.priority;
}

/// Everything found in one typed line.
class QuickAddResult {
  /// Creates a result.
  const QuickAddResult({
    required this.input,
    required this.title,
    required this.tokens,
    this.start,
    this.duration,
    this.deadline,
    this.recurrence,
    this.tags = const <String>[],
    this.priority,
  });

  /// The text that was parsed; token ranges index into it.
  final String input;

  /// The words that are left, tidied. Empty when every word was understood.
  final String title;

  /// What was recognised, in the order typed, never overlapping.
  final List<QuickAddToken> tokens;

  /// When the work is planned: the work date of a task, the start of an
  /// appointment. For a repetition this is its first occurrence.
  final QuickAddMoment? start;

  /// How long it takes: typed, or the length of a typed time range.
  final Duration? duration;

  /// When it must be done.
  final QuickAddMoment? deadline;

  /// How it repeats, with its end, in logical days counted from [start]'s
  /// date. "Every Friday at 3am" is a rule for Thursdays, whose last hours
  /// those are; show the [RecurrenceToken], which holds what was typed.
  final Recurrence? recurrence;

  /// [recurrence] in calendar dates, for a series that is counted from the
  /// date of [start]'s instant, as appointments are.
  Recurrence? get calendarRecurrence {
    final instant = start?.instant;
    if (instant == null || instant.day == start!.date.day) return recurrence;
    return recurrence?.shiftedDays(1);
  }

  /// The tags as typed, each once.
  final List<String> tags;

  /// The priority, or `null` when none was typed.
  final QuickAddPriority? priority;
}
