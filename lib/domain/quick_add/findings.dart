import '../../core/time/logical_day.dart';
import '../recurrence/recurrence.dart';
import 'quick_add_token.dart';
import 'quick_add_vocabulary.dart';

// What the rules hand to the resolver: phrases with their lexeme range,
// understood as language but not yet settled against each other. An hour
// without am or pm, for one, can only be settled once the date is known.

/// A phrase that covers the lexemes from [first] up to [end].
sealed class Finding {
  const Finding(this.first, this.end);

  /// The first lexeme.
  final int first;

  /// One past the last lexeme.
  final int end;
}

/// A phrase that looks like a token and must stay in the title: "Black
/// Friday", "2 hours ago", «قبل يومين».
final class PlainFinding extends Finding {
  /// Creates the finding.
  const PlainFinding(super.first, super.end);
}

/// A date, perhaps with a part of the day.
final class DateFinding extends Finding {
  /// Creates the finding.
  const DateFinding(
    super.first,
    super.end, {
    required this.date,
    this.mark,
    this.isToday = false,
    this.isRelative = false,
    this.isClear = true,
    this.mayBeLunch = false,
  });

  /// The date.
  final LogicalDate date;

  /// The part of the day named with it.
  final TimeMark? mark;

  /// Whether the word was "today" or the like, whose small hours are the
  /// ones that follow.
  final bool isToday;

  /// Whether the word was "tomorrow" or the like, counted from the logical
  /// day.
  final bool isRelative;

  /// Whether this is «غدا» with nothing to tell it from "lunch". Beside a
  /// repetition it is lunch: «كل جمعة غدا عند أهلي».
  final bool mayBeLunch;

  /// Whether nothing else could be meant. A bare weekday name gives way to a
  /// clear date elsewhere in the text.
  final bool isClear;

  /// The same date over other lexemes, with other details.
  DateFinding copyWith({int? first, int? end, TimeMark? mark, bool? isClear}) => DateFinding(
    first ?? this.first,
    end ?? this.end,
    date: date,
    mark: mark ?? this.mark,
    isToday: isToday,
    isRelative: isRelative,
    isClear: isClear ?? this.isClear,
    mayBeLunch: mayBeLunch && mark == null,
  );
}

/// An hour as typed.
class ClockTime {
  /// Creates the hour.
  const ClockTime(this.hour, this.minute, {this.mark, this.is24Hour = false});

  /// The hour, 0 to 23.
  final int hour;

  /// The minute.
  final int minute;

  /// The word that settles the half of the day.
  final TimeMark? mark;

  /// Whether the form itself settles it: "18:30", "07:00".
  final bool is24Hour;

  /// Minutes since midnight, or `null` while the half of the day is open.
  int? get fixedMinute {
    if (is24Hour) return hour * 60 + minute;
    final settled = mark?.apply(hour);
    return settled == null ? null : settled * 60 + minute;
  }
}

/// A time of day or a range.
final class TimeFinding extends Finding {
  /// Creates the finding.
  const TimeFinding(super.first, super.end, {required this.start, this.until, this.isClear = true});

  /// The time, or the start of the range.
  final ClockTime start;

  /// The end of the range.
  final ClockTime? until;

  /// Whether the wording says it is a time. A bare "6:30" gives way to one
  /// that does.
  final bool isClear;
}

/// A part of the day on its own: "in the morning".
final class DayPartFinding extends Finding {
  /// Creates the finding.
  const DayPartFinding(super.first, super.end, this.mark);

  /// The part.
  final TimeMark mark;
}

/// An exact moment counted from now: "in 2 hours".
final class InstantFinding extends Finding {
  /// Creates the finding.
  const InstantFinding(super.first, super.end, this.minutesFromNow);

  /// The distance from now.
  final int minutesFromNow;
}

/// A duration.
final class DurationFinding extends Finding {
  /// Creates the finding.
  const DurationFinding(super.first, super.end, this.minutes);

  /// The length in minutes.
  final int minutes;
}

/// A deadline: a date, a time, or both.
final class DeadlineFinding extends Finding {
  /// Creates the finding.
  const DeadlineFinding(super.first, super.end, {this.date, this.time, required this.isBefore});

  /// The date, when one was typed.
  final DateFinding? date;

  /// The time, when one was typed.
  final TimeFinding? time;

  /// Whether the wording was "before".
  final bool isBefore;
}

/// "until" and a date: the end of a repetition if there is one.
final class UntilFinding extends Finding {
  /// Creates the finding.
  const UntilFinding(super.first, super.end, this.deadline, {required this.mayBeDeadline});

  /// The date with its time, read as a deadline.
  final DeadlineFinding deadline;

  /// The phrase without its time: in "every day until Friday at 9am" the
  /// hour belongs to the repetition, not to its end.
  UntilFinding get withoutTime => deadline.time == null
      ? this
      : UntilFinding(
          first,
          deadline.date!.end,
          DeadlineFinding(
            first,
            deadline.date!.end,
            date: deadline.date,
            isBefore: deadline.isBefore,
          ),
          mayBeDeadline: mayBeDeadline,
        );

  /// The last day.
  LogicalDate get date => deadline.date!.date;

  /// Whether, with nothing repeating, the wording means a deadline («لحد
  /// الخميس»). The English "until" does not.
  final bool mayBeDeadline;
}

/// A repetition.
final class RecurrenceFinding extends Finding {
  /// Creates the finding.
  const RecurrenceFinding(super.first, super.end, this.recurrence, {this.mark, this.dayOfMonth});

  /// The rule.
  final Recurrence recurrence;

  /// The part of the day in "every morning".
  final TimeMark? mark;

  /// The day in "the 1st of every month", from 1 to 31.
  final int? dayOfMonth;
}

/// A tag.
final class TagFinding extends Finding {
  /// Creates the finding.
  const TagFinding(super.first, super.end);
}

/// A priority.
final class PriorityFinding extends Finding {
  /// Creates the finding.
  const PriorityFinding(super.first, super.end, this.priority);

  /// The priority.
  final QuickAddPriority priority;
}
