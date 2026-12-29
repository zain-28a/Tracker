import '../../core/time/logical_day.dart';
import '../recurrence/recurrence.dart';
import 'findings.dart';
import 'quick_add_grammar.dart';
import 'quick_add_resolver.dart';
import 'quick_add_title.dart';
import 'quick_add_token.dart';
import 'quick_add_vocabulary.dart';

export 'quick_add_token.dart';

/// Reads one typed line, in Arabic, English or both, and finds the date,
/// time, duration, deadline, repetition, tags and priority in it.
///
/// It never guesses silently. A number is an hour only when something says
/// so ("at 5", «5 المسا», "6:30"); "5/1", "page 5", «فصل 3» and "Friday or
/// Saturday" stay in the title; text in quotation marks is never read. Where
/// it does choose, the token shows what was read and the moment is flagged
/// ([QuickAddMoment.isHalfOfDayAssumed], [QuickAddMoment.isApproximate]).
///
/// A line holds one of each kind, and any number of tags. The first phrase
/// counts, except that a bare weekday name gives way to a clearer date.
class QuickAddParser {
  /// Creates a parser for days that start at [dayStartHour].
  const QuickAddParser({this.dayStartHour = LogicalDay.defaultStartHour});

  /// The hour at which a logical day starts.
  final int dayStartHour;

  /// Parses [input] as typed at [now].
  ///
  /// [dismissed] holds the [QuickAddToken.dismissalKey] of every token the
  /// user turned back into text.
  QuickAddResult parse(
    String input, {
    required DateTime now,
    Set<String> dismissed = const <String>{},
  }) {
    final resolver = QuickAddResolver(
      now: now,
      day: LogicalDay(startHour: dayStartHour),
    );
    final grammar = QuickAddGrammar(input, today: resolver.today);
    return _Assembly(grammar, resolver, _Chosen.from(grammar.read(dismissed))).build();
  }
}

/// The one finding of each kind that counts.
class _Chosen {
  _Chosen._();

  factory _Chosen.from(List<Finding> findings) {
    final chosen = _Chosen._();
    TimeFinding? time;
    InstantFinding? instant;
    UntilFinding? until;
    for (final finding in findings) {
      switch (finding) {
        case PlainFinding():
          break;
        case DateFinding():
          final current = chosen.date;
          if (current == null || (!current.isClear && finding.isClear)) chosen.date = finding;
        case TimeFinding():
          if (time == null || (!time.isClear && finding.isClear)) time = finding;
        case InstantFinding():
          instant ??= finding;
        case DayPartFinding():
          chosen.dayPart ??= finding;
        case DurationFinding():
          chosen.duration ??= finding;
        case DeadlineFinding():
          chosen.deadline ??= finding;
        case UntilFinding():
          until ??= finding;
        case RecurrenceFinding():
          chosen.recurrence ??= finding;
        case PriorityFinding():
          chosen.priority ??= finding;
        case TagFinding():
          chosen.tags.add(finding);
      }
    }
    chosen._settle(time, instant, until);
    return chosen;
  }

  DateFinding? date;
  TimeFinding? time;
  InstantFinding? instant;
  DayPartFinding? dayPart;
  DurationFinding? duration;
  DeadlineFinding? deadline;
  UntilFinding? until;
  RecurrenceFinding? recurrence;
  PriorityFinding? priority;
  final List<TagFinding> tags = <TagFinding>[];

  void _settle(TimeFinding? time, InstantFinding? instant, UntilFinding? until) {
    if (recurrence != null && (date?.mayBeLunch ?? false)) date = null;
    // "in 2 hours" is a date and a time in one.
    if (instant != null && time == null && recurrence == null && !(date?.isClear ?? false)) {
      this.instant = instant;
      date = null;
    }
    this.time = time;
    final isPartTaken =
        time != null || this.instant != null || date?.mark != null || recurrence?.mark != null;
    if (isPartTaken) dayPart = null;

    if (until == null) return;
    final rule = recurrence?.recurrence;
    if (rule != null) {
      if (rule.isEndless) this.until = until;
    } else if (until.mayBeDeadline && deadline == null) {
      deadline = until.deadline;
    }
  }
}

/// Builds the result out of the chosen findings.
class _Assembly {
  _Assembly(this.grammar, this.resolver, this.chosen);

  final QuickAddGrammar grammar;
  final QuickAddResolver resolver;
  final _Chosen chosen;

  final List<QuickAddToken> _tokens = <QuickAddToken>[];

  QuickAddResult build() {
    final date = chosen.date;
    final around = date?.mark ?? chosen.recurrence?.mark ?? chosen.dayPart?.mark;
    final time = _time(around);
    final repeating = _repeating(time?.start, around);
    final start = repeating?.start ?? _start(time?.start, around);

    if (date != null) {
      _add(
        date,
        (start, end, text, key) => DateToken(
          start: start,
          end: end,
          text: text,
          dismissalKey: key,
          date: date.date,
          dayPart: date.mark?.part,
        ),
      );
    }
    final timed = chosen.time ?? chosen.instant ?? chosen.dayPart;
    final minute = start?.minuteOfDay;
    if (timed != null && minute != null) {
      _add(
        timed,
        (start, end, text, key) => TimeToken(
          start: start,
          end: end,
          text: text,
          dismissalKey: key,
          minuteOfDay: minute,
          endMinuteOfDay: time?.end,
        ),
      );
    }

    _addRecurrence();
    final deadline = _deadline();
    final duration = _duration(time);
    final tags = _tags();
    final priority = chosen.priority;
    if (priority != null) {
      _add(
        priority,
        (start, end, text, key) => PriorityToken(
          start: start,
          end: end,
          text: text,
          dismissalKey: key,
          priority: priority.priority,
        ),
      );
    }

    _tokens.sort((a, b) => a.start.compareTo(b.start));
    return QuickAddResult(
      input: grammar.input,
      title: remainingTitle(grammar.input, _tokens),
      tokens: List<QuickAddToken>.unmodifiable(_tokens),
      start: start,
      duration: duration,
      deadline: deadline,
      recurrence: repeating?.rule,
      tags: tags,
      priority: priority?.priority,
    );
  }

  void _add(Finding finding, QuickAddToken Function(int, int, String, String) create) {
    final start = grammar.lexemes[finding.first].start;
    final end = grammar.lexemes[finding.end - 1].end;
    _tokens.add(create(start, end, grammar.input.substring(start, end), grammar.keyOf(finding)));
  }

  ({SettledTime start, int? end})? _time(TimeMark? around) {
    final time = chosen.time;
    if (time == null) return null;
    final mayBeToday = chosen.recurrence == null && (chosen.date?.isToday ?? true);
    final until = time.until;
    if (until == null) {
      return (
        start: resolver.settle(time.start, around: around, mayBeToday: mayBeToday),
        end: null,
      );
    }
    final range = resolver.settleRange(time.start, until, around: around, mayBeToday: mayBeToday);
    return (start: range.start, end: range.end);
  }

  QuickAddMoment? _start(SettledTime? time, TimeMark? around) {
    final instant = chosen.instant;
    if (instant != null) return resolver.after(instant.minutesFromNow);
    return resolver.moment(date: chosen.date, time: time, part: around);
  }

  ({QuickAddMoment start, Recurrence rule})? _repeating(SettledTime? time, TimeMark? around) {
    final found = chosen.recurrence;
    if (found == null) return null;
    final until = chosen.until;
    return resolver.repeating(
      until == null ? found.recurrence : found.recurrence.copyWith(until: until.date),
      date: chosen.date,
      time: time,
      part: around,
      dayOfMonth: found.dayOfMonth,
    );
  }

  void _addRecurrence() {
    final found = chosen.recurrence;
    if (found == null) return;
    _add(
      found,
      (start, end, text, key) => RecurrenceToken(
        start: start,
        end: end,
        text: text,
        dismissalKey: key,
        recurrence: found.recurrence,
        dayPart: found.mark?.part,
      ),
    );
    final until = chosen.until;
    if (until == null) return;
    _add(
      until,
      (start, end, text, key) => RecurrenceEndToken(
        start: start,
        end: end,
        text: text,
        dismissalKey: key,
        until: until.date,
      ),
    );
  }

  QuickAddMoment? _deadline() {
    final found = chosen.deadline;
    if (found == null) return null;
    // "Sunday, before 5pm": the time is on the day typed apart from it.
    final date = found.date ?? chosen.date;
    final clock = found.time?.start;
    final time = clock == null
        ? null
        : resolver.settle(clock, around: date?.mark, mayBeToday: date?.isToday ?? true);
    final moment = resolver.moment(date: date, time: time, part: date?.mark)!;
    _add(
      found,
      (start, end, text, key) => DeadlineToken(
        start: start,
        end: end,
        text: text,
        dismissalKey: key,
        moment: moment,
        isBefore: found.isBefore,
      ),
    );
    return moment;
  }

  Duration? _duration(({SettledTime start, int? end})? time) {
    final found = chosen.duration;
    if (found == null) {
      final end = time?.end;
      if (end == null) return null;
      return Duration(minutes: QuickAddResolver.rangeLength(time!.start.minute, end));
    }
    final duration = Duration(minutes: found.minutes);
    _add(
      found,
      (start, end, text, key) =>
          DurationToken(start: start, end: end, text: text, dismissalKey: key, duration: duration),
    );
    return duration;
  }

  List<String> _tags() {
    final byKey = <String, String>{};
    for (final found in chosen.tags) {
      _add(found, (start, end, text, key) {
        final tag = text.substring(1);
        byKey.putIfAbsent(key, () => tag);
        return TagToken(start: start, end: end, text: text, dismissalKey: key, tag: tag);
      });
    }
    return List<String>.unmodifiable(byKey.values);
  }
}
