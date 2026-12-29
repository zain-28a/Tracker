import 'package:disciline/domain/insights/insights.dart';
import 'package:disciline/domain/models/json.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/reports/reports.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:disciline/domain/tasks/tasks.dart';
import 'package:flutter_test/flutter_test.dart';

import 'simulated_user.dart';

String clean(String text) => text.replaceAll(RegExp('[\u2068\u2069]'), '');

/// Every "number noun" in an Arabic text whose noun has the wrong form.
List<String> wrongArabicCounts(String text) {
  const few = <String>[
    'أيام', 'أسابيع', 'نقاط', 'مهام', 'مرات', 'تسجيلات', 'أهداف', 'ساعات', 'دقائق', 'مواعيد', //
  ];
  const singular = <String>[
    'يوم', 'يومًا', 'أسبوع', 'أسبوعًا', 'نقطة', 'مهمة', 'مرة', 'تسجيل', 'تسجيلًا', 'هدف', //
    'هدفًا', 'ساعة', 'دقيقة', 'موعد', 'موعدًا',
  ];
  const feminine = <String>['نقطة', 'مهمة', 'مرة', 'ساعة', 'دقيقة'];
  final wrong = <String>[];
  for (final match in RegExp(r'(?<![\d.,:])(\d[\d,]*) ([\u0600-\u06FF]+)').allMatches(text)) {
    final count = int.parse(match[1]!.replaceAll(',', ''));
    final noun = match[2]!;
    final isFew = few.contains(noun);
    if (!isFew && !singular.contains(noun)) continue;
    if (count == 0) continue;
    final tail = count % 100;
    final ok = count < 3
        ? false
        : tail >= 3 && tail <= 10
        ? isFew
        : tail >= 11
        ? !isFew && (feminine.contains(noun) || noun.endsWith('ًا'))
        : !isFew && !noun.endsWith('ًا');
    if (!ok) wrong.add(match[0]!);
  }
  return wrong;
}

/// Every "number noun" in an English text whose noun has the wrong number.
List<String> wrongEnglishCounts(String text) => <String>[
  for (final match in RegExp(
    r'(?<!\d)(?<!\d[.,:])(\d[\d,]*) (day|week|point|task|time|deadline|hour|minute|goal|entry|entries)(s?)\b',
  ).allMatches(text))
    if ((match[1] == '1') == (match[3] == 's' || match[2] == 'entries')) match[0]!,
];

/// Checks [fact] against the records themselves, without the gatherer.
String? falsehood(Fact fact, ReportFacts facts, SimulatedUser user) {
  int number(String slot) => (fact.values[slot]! as CountValue).count;
  double amount(String slot) => (fact.values[slot]! as AmountValue).amount;
  final span = facts.span;
  final histories = <TrackerHistory>[
    for (final t in user.trackers) user.historyOf(t.id, span.last),
  ];
  final scorers = <TrackerScorer>[for (final h in histories) h.scorer];
  final before = ReportFacts.spanOf(facts.kind, span.first.previous);
  int overall(DateSpan span) => (Adherence.ofPeriod(scorers, span.first, span.last)! * 100).round();
  List<DayResult> daysOf(String id, DateSpan span) => histories
      .firstWhere((h) => h.id == id)
      .scorer
      .between(span.first, span.last)
      .where((d) => d.isScheduled)
      .toList();
  double sumOf(String id, DateSpan span) => histories
      .firstWhere((h) => h.id == id)
      .scorer
      .between(span.first, span.last)
      .fold(0, (sum, d) => sum + (d.total ?? 0));
  double shareOf(String id, DateSpan span) {
    final days = daysOf(id, span);
    return days.fold<double>(0, (sum, d) => sum + d.score!) / days.length;
  }

  final id = fact.trackerId;
  bool ok = true;
  switch (fact.kind) {
    case FactKind.openFull:
      ok = overall(span) == 100;
    case FactKind.openHigh || FactKind.openGood || FactKind.openMixed || FactKind.openLow:
    case FactKind.openFirst:
      ok = number('percent') == overall(span);
      if (fact.kind == FactKind.openFirst) {
        ok = ok && !user.entries.any((e) => !e.isSkip && e.day.isBefore(span.first));
      }
    case FactKind.openUp || FactKind.compareUp:
      ok = overall(span) - overall(before) == number('points') && number('prev') == overall(before);
    case FactKind.openDown || FactKind.compareDown:
      ok = overall(before) - overall(span) == number('points') && number('prev') == overall(before);
    case FactKind.openFlat || FactKind.compareFlat:
      ok = (overall(before) - overall(span)).abs() <= 2;
    case FactKind.trackerFull:
      ok =
          daysOf(id!, span).every((d) => d.isMet) &&
          daysOf(id, span).length == number('met') &&
          histories.where((h) {
                final days = daysOf(h.id, span);
                return days.isNotEmpty && days.every((d) => d.isMet);
              }).length ==
              1;
    case FactKind.severalFull:
      ok =
          daysOf(id!, span).every((d) => d.isMet) &&
          histories.where((h) {
                final days = daysOf(h.id, span);
                return days.isNotEmpty && days.every((d) => d.isMet);
              }).length ==
              number('count');
    case FactKind.trackerBest:
      ok =
          (shareOf(id!, span) * 100).round() == number('percent') &&
          histories.every(
            (h) =>
                h.id == id || daysOf(h.id, span).isEmpty || shareOf(h.id, span) < shareOf(id, span),
          );
    case FactKind.trackerUp || FactKind.trackerDown || FactKind.limitKept:
      ok =
          daysOf(id!, span).length == number('scheduled') &&
          daysOf(id, span).where((d) => d.isMet).length == number('met');
      if (ok && fact.values.containsKey('points')) {
        final change = shareOf(id, span) - shareOf(id, before);
        ok =
            (change.abs() * 100).round() == number('points') &&
            (change > 0) == (fact.kind == FactKind.trackerUp);
      }
    case FactKind.trackerMissed:
      ok = daysOf(id!, span).where((d) => !d.isMet).length == number('missed');
    case FactKind.trackerNone:
      ok = !user.entries.any((e) => e.trackerId == id && !e.isSkip && span.contains(e.day));
    case FactKind.timeMore:
      ok = (sumOf(id!, span) - sumOf(id, before) - amount('gain')).abs() < 1;
    case FactKind.timeLess:
      ok = (sumOf(id!, before) - sumOf(id, span) - amount('loss')).abs() < 1;
    case FactKind.amountMore:
      ok =
          (sumOf(id!, before) - amount('prev')).abs() < 1e-6 &&
          (sumOf(id, span) - amount('total')).abs() < 1e-6;
    case FactKind.recordDay:
      final date = (fact.values['date']! as DateValue).date;
      ok = histories
          .firstWhere((h) => h.id == id)
          .totals(user.start, span.last)
          .entries
          .every((e) => e.key == date || e.value <= amount('value'));
    case FactKind.recordRun || FactKind.runGoing:
      final history = histories.firstWhere((h) => h.id == id);
      final streak = history.scorer.streak(span.last);
      ok = streak.current == number('run');
      if (fact.kind == FactKind.recordRun) ok = ok && streak.longest == number('run');
    case FactKind.tasksAll || FactKind.tasksMost || FactKind.tasksSlipped:
      final planned = user.tasks.where((t) => TaskAdherence.plannedDays(t).any(span.contains));
      final left = planned.where((t) => t.completion?.day.isAfter(t.workDate!.date) ?? true);
      ok = planned.length == number('planned');
      if (fact.kind == FactKind.tasksSlipped) ok = ok && left.length == number('left');
      if (fact.kind == FactKind.tasksAll) ok = ok && left.isEmpty;
    case FactKind.bestDay || FactKind.worstDay:
      final date = (fact.values['date']! as DateValue).date;
      final own = Adherence.ofDay(scorers, date)!;
      ok = (own * 100).round() == number('percent') && span.contains(date);
      for (final day in span.days) {
        final value = Adherence.ofDay(scorers, day);
        if (day == date || value == null) continue;
        ok = ok && (fact.kind == FactKind.bestDay ? value < own : value > own);
      }
    default:
      return null;
  }
  return ok ? null : 'untrue: ${fact.signature} in $span';
}

void main() {
  group('the phrases', () {
    for (final language in ReportLanguage.all) {
      final code = language.code;

      test('$code: every kind has phrases for either tone, whatever the fact', () {
        for (final kind in FactKind.values) {
          final phrases = language.phrases[kind] ?? const <String>[];
          for (final other in <String>['c|', 'd|']) {
            final left = phrases.where((p) {
              final marks = ReportLanguage.marksOf(p);
              return !marks.contains(other) && !marks.contains('u|') && !marks.contains('p|');
            });
            expect(left.length, greaterThanOrEqualTo(2), reason: '$kind without $other');
          }
        }
        for (final kind in FactKind.values.where((k) => k.role == ReportRole.opening)) {
          expect(language.headlines[kind], isNotEmpty, reason: '$kind');
        }
        expect(
          language.phrases.values.expand((p) => p).length +
              language.headlines.values.expand((p) => p).length,
          greaterThan(400),
        );
      });

      test('$code: no phrase asks for a value its fact does not have', () {
        for (final bank in <Map<FactKind, List<String>>>[language.phrases, language.headlines]) {
          for (final MapEntry(key: kind, value: phrases) in bank.entries) {
            for (final phrase in phrases) {
              expect(kind.slots, containsAll(ReportLanguage.slotsOf(phrase)), reason: phrase);
            }
          }
        }
      });

      test('$code: no two phrases are the same, and each ends a sentence', () {
        final all = <String>[
          for (final phrase in language.phrases.values.expand((p) => p))
            ReportLanguage.templateOf(phrase),
        ];
        expect(all.toSet().length, all.length);
        for (final phrase in all) {
          expect(phrase, endsWith('.'));
          expect(phrase, isNot(contains('  ')));
          expect(phrase, isNot(contains('!')));
        }
      });
    }

    test('ar: a name is never the subject of a verb', () {
      // Its gender is not known, so nothing may agree with it.
      final verbs = RegExp(
        r'(?<!هدف |متتبع |حد )\{(name|other)\} (كان|كانت|ارتفع|تراجع|زاد|نقص|بلغ|وصل|تحقق|احتاج|يحتاج)',
      );
      for (final phrase in phrasesAr) {
        expect(verbs.hasMatch(phrase), isFalse, reason: phrase);
      }
    });
  });

  group('counting', () {
    test('Arabic nouns after every number', () {
      final days = ArabicReport.nouns['days']!;
      expect(<int>[1, 2, 3, 10, 11, 99, 100, 101, 103, 111, 200].map(days.after), <String>[
        'يوم واحد',
        'يومان',
        '3 أيام',
        '10 أيام',
        '11 يومًا',
        '99 يومًا',
        '100 يوم',
        '101 يوم',
        '103 أيام',
        '111 يومًا',
        '200 يوم',
      ]);
      expect(days.after(2, form: 'g'), 'يومين');
      expect(days.after(1, form: 'a'), 'يومًا واحدًا');
      for (final noun in ArabicReport.nouns.values) {
        for (var n = 3; n < 320; n++) {
          expect(wrongArabicCounts(noun.after(n)), isEmpty);
        }
      }
      expect(wrongArabicCounts('3 يومًا و12 أيام'), hasLength(2));
      expect(wrongEnglishCounts('1 days, 2 day, 1 entries, 1 hour, 11 days'), hasLength(3));
    });

    test('lengths of time in words', () {
      String ar(double seconds, [String? form]) => ReportLanguage.ar.value(
        AmountValue(seconds, AmountKind.time),
        kind: ReportKind.week,
        form: form,
      );
      expect(ar(3600), 'ساعة');
      expect(ar(2 * 3600 + 1200), 'ساعتان و20 دقيقة');
      expect(ar(2 * 3600 + 120, 'g'), 'ساعتين ودقيقتين');
      expect(ar(11 * 3600 + 300), '11 ساعة و5 دقائق');
      expect(ar(20), 'دقيقة');
      expect(
        ReportLanguage.en.value(const AmountValue(3660, AmountKind.time), kind: ReportKind.week),
        '1 hour 1 minute',
      );
    });

    test('numbers', () {
      expect(ReportLanguage.number(1234567), '1,234,567');
      expect(ReportLanguage.number(12.5), '12.5');
      expect(ReportLanguage.number(8), '8');
      expect(ReportLanguage.number(161.4), '161');
    });

    test('the hash is the same everywhere', () {
      expect(stableHash(''), 0x811c9dc5 ^ (0x811c9dc5 >> 15));
      expect(stableHash('a'), 0xe40c292c ^ (0xe40c292c >> 15));
    });
  });

  // Thousands of different records, in parts so that a failure names its seeds.
  const users = 2400;
  const parts = 8;
  final kindsSeen = <FactKind>{};
  final structuresSeen = <int>{};
  for (var part = 0; part < parts; part++) {
    test('simulated users, part ${part + 1} of $parts', () {
      for (var seed = part * users ~/ parts; seed < (part + 1) * users ~/ parts; seed++) {
        final user = SimulatedUser(seed);
        final runs = <List<(ReportFacts, ReportPlan)>>[
          user.weekly(count: 3),
          if (seed % 4 == 0)
            user.reports(ReportKind.month, <LogicalDate>[
              LogicalDate(2026, 10, 1),
              LogicalDate(2026, 11, 1),
            ]),
        ];
        for (final reports in runs) {
          for (final (i, (facts, plan)) in reports.indexed) {
            final where = 'seed $seed ${facts.span}';
            structuresSeen.add(plan.structure);
            final marks = plan.marks;

            // What it says is true, and nothing contradicts anything.
            final told = plan.write(facts, ReportLanguage.en).sentences.map((s) => s.fact).toList();
            kindsSeen.addAll(told.map((f) => f.kind));
            for (final fact in told) {
              expect(falsehood(fact, facts, user), isNull, reason: where);
            }
            expect(told.map((f) => f.kind).toSet().length, told.length, reason: where);
            final body = told.where(
              (f) => f.kind.role == ReportRole.highlight || f.kind.role == ReportRole.slip,
            );
            final named = <String>[for (final fact in body) ?fact.trackerId];
            expect(named.toSet().length, named.length, reason: '$where: one tracker twice');
            expect(told.where((f) => f.kind.role == ReportRole.opening), hasLength(1));
            expect(
              told.where((f) => f.kind.role == ReportRole.suggestion).length,
              lessThanOrEqualTo(1),
            );
            if (told.any((f) => f.kind == FactKind.keep)) {
              expect(body.where((f) => f.kind.role == ReportRole.slip), isEmpty);
            }

            // Little data, few words.
            final limit = facts.kind == ReportKind.month ? 14 : 10;
            expect(told.length, lessThanOrEqualTo(limit), reason: where);
            if (facts.kind == ReportKind.week && facts.activeDays <= 2) {
              expect(told.length, lessThanOrEqualTo(4), reason: where);
            }

            // Well formed, in both languages.
            for (final language in ReportLanguage.all) {
              final text = clean(plan.write(facts, language).plain);
              expect(text, isNot(matches(RegExp(r'[{}|]|null|NaN|  '))), reason: where);
              expect(
                language.code == 'ar' ? wrongArabicCounts(text) : wrongEnglishCounts(text),
                isEmpty,
                reason: '$where\n$text',
              );
              // "0 of 5" and the like have their own sentences.
              expect(text, isNot(matches(RegExp(r'\b0 (of|days|من)\b'))), reason: '$where\n$text');
            }

            // The same again for the same data, also after being stored.
            final stored = ReportPlan.fromJson(JsonReader.of(plan.toJson()));
            expect(stored.marks, marks);
            expect(
              stored.write(facts, ReportLanguage.ar).plain,
              plan.write(facts, ReportLanguage.ar).plain,
            );

            // Nothing sounds like the report before.
            if (i > 0) {
              final last = reports[i - 1].$2.marks;
              expect(
                marks.intersection(last).where((m) => !m.startsWith('fact')).where((m) {
                  // Two headlines may lead with the same goal, in other words.
                  return !m.startsWith('headline');
                }),
                isEmpty,
                reason: where,
              );
            }
          }
        }
      }
    });
  }

  test('the simulated users brought up nearly everything there is to say', () {
    final missing = FactKind.values.toSet().difference(kindsSeen);
    expect(missing, isEmpty);
    expect(structuresSeen.length, ReportPlanner.structures.length);
  });

  test('nothing logged gives no report, not an empty one', () {
    final user = SimulatedUser(3)
      ..entries.clear()
      ..tasks.clear();
    expect(user.facts(ReportKind.week, user.end), isNull);
  });

  test('what was logged after the week does not change its report', () {
    final user = SimulatedUser(11);
    final week = user.end.addDays(-7);
    final before = user.facts(ReportKind.week, week)!.fingerprint;
    user.entries.removeWhere((e) => e.day.isAfter(week));
    expect(user.facts(ReportKind.week, week)!.fingerprint, before);
  });
}

Iterable<String> get phrasesAr => ReportLanguage.ar.phrases.values.expand((p) => p);
