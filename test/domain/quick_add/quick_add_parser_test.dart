import 'dart:math';

import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/quick_add/quick_add_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/time_zone.dart';
import 'quick_add_support.dart';

void main() {
  group('tokens', () {
    test('each has its kind, its value and its range', () {
      const input = 'gym tomorrow 6pm for 1h before Friday every day #health !high';
      final tokens = parse(input).tokens;
      expect(tokens.map((t) => t.kind), <QuickAddTokenKind>[
        QuickAddTokenKind.date,
        QuickAddTokenKind.time,
        QuickAddTokenKind.duration,
        QuickAddTokenKind.deadline,
        QuickAddTokenKind.recurrence,
        QuickAddTokenKind.tag,
        QuickAddTokenKind.priority,
      ]);
      expect(tokens.map((t) => t.text), <String>[
        'tomorrow',
        '6pm',
        'for 1h',
        'before Friday',
        'every day',
        '#health',
        '!high',
      ]);
      expect((tokens[0] as DateToken).date, LogicalDate(2026, 12, 29));
      expect((tokens[1] as TimeToken).minuteOfDay, 18 * 60);
      expect((tokens[2] as DurationToken).duration, const Duration(hours: 1));
      expect((tokens[3] as DeadlineToken).isBefore, isTrue);
      expect((tokens[5] as TagToken).tag, 'health');
    });

    test('ranges index the text as typed, diacritics and direction marks included', () {
      const input = '\u200Fمُراجعة بُكـرَا\u200F ٥ المسا';
      final result = parse(input);
      expect(describe(result), '12-29 17:00');
      expect(result.title, contains('مُراجعة'));
      for (final token in result.tokens) {
        expect(input.substring(token.start, token.end), token.text);
      }
      expect(result.tokens.first.text, startsWith('بُكـرَا'));
    });

    test('a range of hours carries both ends', () {
      final token = parse('shift 10pm-2am').tokens.single as TimeToken;
      expect((token.minuteOfDay, token.endMinuteOfDay), (22 * 60, 2 * 60));
    });

    test('an end typed apart from the repetition is a token of its own', () {
      final tokens = parse('كل يوم دواء حتى 5 يناير').tokens;
      expect(tokens.last, isA<RecurrenceEndToken>());
      expect((tokens.last as RecurrenceEndToken).until, LogicalDate(2027, 1, 5));
    });

    test('empty and blank input', () {
      for (final input in <String>['', '   ', '\u200F']) {
        final result = parse(input);
        expect(result.tokens, isEmpty);
        expect(result.start, isNull);
      }
      expect(parse('tomorrow 6pm').title, isEmpty);
    });
  });

  group('dismissing', () {
    test('a dismissed token stays in the title, and still does after more typing', () {
      final key = parse('gym friday').tokens.single.dismissalKey;
      final result = parse('gym friday 6pm', dismissed: <String>{key});
      expect(result.title, 'gym friday');
      expect(describe(result), '*12-28 18:00');
    });

    test('the next candidate takes the place of the one dismissed', () {
      const input = 'move the call today to tomorrow, or maybe not';
      expect(parse(input).tokens, isEmpty);
      const second = 'Thursday notes, send on Saturday';
      expect(parse(second).title, 'Thursday notes, send');
      final key = parse(second).tokens.single.dismissalKey;
      final result = parse(second, dismissed: <String>{key});
      expect(result.title, 'notes, send on Saturday');
    });

    test('nothing inside a dismissed phrase is read instead', () {
      final key = parse('read by Friday 5pm').tokens.single.dismissalKey;
      final result = parse('read by Friday 5pm', dismissed: <String>{key});
      expect(result.tokens, isEmpty);
      expect(result.title, 'read by Friday 5pm');
    });
  });

  group('the reference instant', () {
    test('after midnight it is still the day before', () {
      final lateNight = DateTime(2026, 12, 29, 1, 30);
      expect(describe(parse('gym tomorrow', now: lateNight)), '12-29');
      expect(describe(parse('read today', now: lateNight)), '12-28');
      expect(describe(parse('مشي بكرا', now: lateNight)), '12-29');
    });

    test('the start of the day is a setting', () {
      final result = const QuickAddParser(dayStartHour: 0)
          .parse('flight 5 January 3am', now: DateTime(2026, 12, 29, 1, 30));
      expect(result.start!.date, LogicalDate(2027, 1, 5));
      expect(result.start!.instant, DateTime(2027, 1, 5, 3));
    });

    test('small hours: with a date they are on it, at night they follow it', () {
      expect(parse('flight 5 January 3am').start!.instant, DateTime(2027, 1, 5, 3));
      expect(parse('حفلة الخميس 1 بالليل').start!.instant, DateTime(2027, 1, 1, 1));
      expect(parse('call today at 2am').start!.instant, DateTime(2026, 12, 29, 2));
      expect(parse('call at midnight').start!.instant, DateTime(2026, 12, 29));
    });

    test('a time that has passed and has no date is tomorrow', () {
      expect(describe(parse('gym 9am')), '*12-29 09:00');
      expect(describe(parse('gym today 9am')), '12-28 09:00');
    });

    test('tonight, typed after nine, has no stand-in hour', () {
      expect(describe(parse('movie tonight', now: DateTime(2026, 12, 28, 22))), '12-28');
    });

    test('today\'s weekday means next week, "this" means today', () {
      expect(parse('call monday').start!.date, LogicalDate(2027, 1, 4));
      expect(parse('call this monday').start!.date, LogicalDate(2026, 12, 28));
      expect(parse('اتصال هالاثنين').start!.date, LogicalDate(2026, 12, 28));
    });

    test('next week begins on kWeekStart, on every day of this one', () {
      expect(kWeekStart, DateTime.sunday);
      // Sunday the 27th to Saturday the 2nd.
      for (var day = 27; day <= 33; day++) {
        final now = DateTime(2026, 12, day, 10);
        expect(parse('plan next week', now: now).start!.date, LogicalDate(2027, 1, 3));
        expect(parse('call next tuesday', now: now).start!.date, LogicalDate(2027, 1, 5));
      }
    });

    test('years', () {
      LogicalDate? date(String text) => parse(text).start?.date;
      expect(date('trip 27 December'), LogicalDate(2027, 12, 27));
      expect(date('trip 28 December'), LogicalDate(2026, 12, 28));
      expect(date('birthday 29 February'), LogicalDate(2028, 2, 29));
      expect(date('السفر 5 يناير 2030'), LogicalDate(2030, 1, 5));
      expect(date('trip 5 January 2020'), isNull);
    });

    test('a wall-clock time holds across a clock change', () {
      setTimeZone('EST5EDT,M3.2.0,M11.1.0');
      addTearDown(() => setTimeZone('UTC0'));
      final result = parse('gym tomorrow 6pm', now: DateTime(2027, 3, 13, 10));
      expect(result.start!.instant, DateTime(2027, 3, 14, 18));
      expect(result.start!.date, LogicalDate(2027, 3, 14));
    }, skip: !canSetTimeZone);
  });

  test('typing any line letter by letter never fails and never breaks a range', () {
    const parts = <String>[
      'gym', 'tomorrow', 'بكرا', 'الساعة', '5', '٥', ':', '30', 'pm', 'المسا', 'every', 'كل', //
      'يوم', 'day', 'الخميس', 'friday', 'before', 'قبل', 'for', 'لمدة', '1h', 'ساعة', 'ونص', '#',
      'tag', '!', 'high', '/', '-', 'to', 'ل', 'من', '"', '«', '»', '.', ',', 'و', 'next', 'الجاي',
      'in', 'بعد', '3', '15th', 'january', 'شباط', '2027', 'the', 'or', 'أو', '😀', 'İ', '\n',
      'until', 'حتى', 'times', 'مرات', 'إلا', 'ربع', 'الأسبوع', 'month', 'at', '99999999999999',
    ];
    final random = Random(7);
    final watch = Stopwatch()..start();
    for (var round = 0; round < 6000; round++) {
      final input = <String>[
        for (var i = random.nextInt(9); i >= 0; i--)
          '${parts[random.nextInt(parts.length)]}${random.nextInt(4) == 0 ? '' : ' '}',
      ].join();
      final result = parse(input);
      var last = 0;
      for (final token in result.tokens) {
        expect(token.start, greaterThanOrEqualTo(last), reason: input);
        expect(token.end, greaterThan(token.start), reason: input);
        last = token.end;
      }
      expect(last, lessThanOrEqualTo(input.length));
      // Dismissing everything, over and over, always ends in the whole text.
      final dismissed = <String>{};
      for (var left = result; left.tokens.isNotEmpty; left = parse(input, dismissed: dismissed)) {
        final before = dismissed.length;
        dismissed.addAll(left.tokens.map((t) => t.dismissalKey));
        expect(dismissed.length, greaterThan(before), reason: input);
      }
    }
    watch.stop();
    // Generous: the point is to notice a rule that has become exponential.
    expect(watch.elapsed, lessThan(const Duration(seconds: 60)));
  });
}
