import '../../core/time/logical_day.dart';
import 'amount_rules.dart';
import 'calendar_rules.dart';
import 'date_rules.dart';
import 'deadline_rules.dart';
import 'findings.dart';
import 'label_rules.dart';
import 'quick_add_text.dart';
import 'quick_add_vocabulary.dart';
import 'recurrence_rules.dart';
import 'time_rules.dart';

/// All the rules together: reads one line from left to right and lists the
/// phrases it understands.
class QuickAddGrammar extends LexemeReader
    with
        AmountRules,
        CalendarRules,
        DateRules,
        TimeRules,
        DeadlineRules,
        RecurrenceRules,
        LabelRules {
  /// Prepares to read [input] as typed on [today].
  QuickAddGrammar(super.input, {required this.today});

  @override
  final LogicalDate today;

  /// Whether something in the line repeats.
  bool _repeats(Set<String> dismissed) {
    for (var i = 0; i < length; i++) {
      final found = canStart(i) ? recurrenceAt(i) : null;
      if (found is! RecurrenceFinding || !canEnd(found.end)) continue;
      if (!dismissed.contains(keyOf(found))) return true;
    }
    return false;
  }

  /// The key under which the lexemes of [finding] can be dismissed: their
  /// folded text, whatever the spacing.
  String keyOf(Finding finding) =>
      <String>[for (var i = finding.first; i < finding.end; i++) at(i)].join(' ');

  /// The findings in reading order, never overlapping. Phrases that must
  /// stay text are left out, as are those whose key is in [dismissed].
  List<Finding> read(Set<String> dismissed) {
    // The order matters where two rules can start on the same word: "every"
    // before the weekday after it, "in 2 hours" before "2 hours".
    final rules = <Finding? Function(int)>[
      tagAt,
      priorityAt,
      recurrenceAt,
      deadlineAt,
      instantAt,
      durationAt,
      _soleDateAt,
      _soleTimeAt,
      dayPartAt,
    ];
    final findings = <Finding>[];
    var i = 0;
    while (i < length) {
      var finding = canStart(i) ? _firstOf(rules, i) : null;
      if (finding is UntilFinding && _repeats(dismissed)) finding = finding.withoutTime;
      if (finding == null) {
        i++;
        continue;
      }
      if (finding is! PlainFinding && !dismissed.contains(keyOf(finding))) findings.add(finding);
      i = finding.end;
    }
    return findings;
  }

  Finding? _firstOf(List<Finding? Function(int)> rules, int i) {
    for (final rule in rules) {
      final finding = rule(i);
      if (finding != null && canEnd(finding.end)) return finding;
    }
    return null;
  }

  /// A date, unless it is one of two: "Friday or Saturday", «من الأحد
  /// للخميس». Picking one of them would be a guess.
  Finding? _soleDateAt(int i) {
    final date = dateAt(i);
    if (date is! DateFinding) return date;
    final joined = skip(alternativeWords, date.end);
    final next = at(date.end);
    if (joined == null && !next.startsWith('و') && !next.startsWith('ل')) return date;
    final other = dateAt(joined ?? date.end);
    return other is DateFinding ? PlainFinding(i, other.end) : date;
  }

  /// A time, unless it is one of two: "5pm or 6pm", «الساعة 5 أو 6».
  Finding? _soleTimeAt(int i) {
    final time = timeAt(i);
    if (time is! TimeFinding) return time;
    final or = skip(const <String>{'or', 'and', 'او', 'ولا', 'و'}, time.end);
    if (or == null) return time;
    final other = timeAt(or)?.end ?? wholeNumber(or)?.end;
    return other == null ? time : PlainFinding(i, other);
  }
}
