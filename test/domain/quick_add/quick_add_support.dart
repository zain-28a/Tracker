import 'package:disciline/domain/quick_add/quick_add_parser.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

/// Monday 28 December 2026, ten in the morning.
///
/// Tuesday is the 29th, Thursday the 31st, Friday 1 January, and the next
/// week starts on Sunday 3 January.
final DateTime monday10 = DateTime(2026, 12, 28, 10);

/// One line of a table: what is typed, the title left, and the facts found
/// in the notation of [describe].
typedef Case = (String input, String title, String facts);

QuickAddResult parse(String input, {DateTime? now, Set<String> dismissed = const <String>{}}) =>
    const QuickAddParser().parse(input, now: now ?? monday10, dismissed: dismissed);

const List<String> _days = <String>['', 'mo', 'tu', 'we', 'th', 'fr', 'sa', 'su'];

String _two(int n) => n.toString().padLeft(2, '0');

/// `MM-dd HH:mm`, with `?` when am or pm was assumed, `~` for a stand-in for
/// a part of the day, and `*` in front when no date was typed.
String _moment(QuickAddMoment moment) {
  final minute = moment.minuteOfDay;
  return <String>[
    if (moment.isDateImplied) '*',
    _two(moment.date.month),
    '-',
    _two(moment.date.day),
    if (minute != null) ' ${_two(minute ~/ 60)}:${_two(minute % 60)}',
    if (moment.isHalfOfDayAssumed) '?',
    if (moment.isApproximate) '~',
  ].join();
}

String _rule(Recurrence rule) => <String>[
  'every ${rule.interval} ${rule.unit.name}',
  if (rule.weekdays.isNotEmpty) (rule.weekdays.toList()..sort()).map((d) => _days[d]).join('+'),
  if (rule.until != null) 'until ${_two(rule.until!.month)}-${_two(rule.until!.day)}',
  if (rule.count != null) 'x${rule.count}',
].join(' ');

/// All that was found, as one line: `12-29 17:00, 60m, due 12-31, every 1
/// day, #tag, !high`.
String describe(QuickAddResult result) => <String>[
  if (result.start != null) _moment(result.start!),
  if (result.duration != null) '${result.duration!.inMinutes}m',
  if (result.deadline != null) 'due ${_moment(result.deadline!)}',
  if (result.recurrence != null) _rule(result.recurrence!),
  for (final tag in result.tags) '#$tag',
  if (result.priority != null) '!${result.priority!.name}',
].join(', ');

/// Runs a table, one test per line, and checks the ranges of every token.
void runTable(String name, List<Case> cases, {DateTime? now}) {
  group(name, () {
    for (final (input, title, facts) in cases) {
      test(input, () {
        final result = parse(input, now: now);
        expect('${result.title} | ${describe(result)}', '$title | $facts');
        var last = 0;
        for (final token in result.tokens) {
          expect(token.start, greaterThanOrEqualTo(last), reason: 'tokens overlap');
          expect(token.end, greaterThan(token.start));
          expect(input.substring(token.start, token.end), token.text);
          expect(token.text, token.text.trim());
          last = token.end;
        }
      });
    }
  });
}
