import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/recurrence/recurrence.dart';
import 'package:disciline/domain/tasks/task_date.dart';
import 'package:disciline/features/planning/planning_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tasks/support.dart';

Future<PlanningText> _text(WidgetTester tester, String language, {DateTime? at}) async {
  final harness = await openHarness(tester, language);
  if (at != null) harness.clock.time = at;
  late PlanningText text;
  await pumpScreen(
    tester,
    harness,
    Builder(
      builder: (context) {
        text = PlanningText.of(context);
        return const SizedBox();
      },
    ),
  );
  return text;
}

void main() {
  testWidgets('days near today by name, others in full', (tester) async {
    final text = await _text(tester, 'en');
    expect(text.day(dec(10)), 'Today');
    expect(text.day(dec(11), inSentence: true), 'tomorrow');
    expect(text.day(dec(9)), 'Yesterday');
    expect(text.day(dec(16)), 'Wednesday');
    expect(text.day(dec(17)), 'Thursday 17 December');
    expect(text.day(LogicalDate(2027, 1, 4)), 'Monday 4 January 2027');
  });

  testWidgets('the small hours are named by the day on the calendar', (tester) async {
    final text = await _text(tester, 'en');
    // The night that ends logical Thursday, the 10th.
    expect(text.taskDate(TaskDate(dec(10), minutes: 120)), 'Tomorrow, 2:00 AM');
    final late = await _text(tester, 'en', at: DateTime(2026, 12, 11, 1));
    expect(late.today, dec(10));
    expect(late.taskDate(TaskDate(dec(10), minutes: 120)), 'Today, 2:00 AM');
  });

  testWidgets('rules of repetition in English', (tester) async {
    final text = await _text(tester, 'en');
    String rule(Recurrence recurrence) => text.recurrence(recurrence);
    expect(rule(const Recurrence(unit: RecurrenceUnit.day)), 'Every day');
    expect(rule(const Recurrence(unit: RecurrenceUnit.month, interval: 2)), 'Every 2 months');
    expect(
      rule(const Recurrence(unit: RecurrenceUnit.week, weekdays: <int>{2, 7}, count: 3)),
      'Every week on Sunday and Tuesday, 3 times in all',
    );
    expect(
      rule(Recurrence(unit: RecurrenceUnit.day, interval: 3, until: dec(31))),
      'Every 3 days, until Thursday 31 December',
    );
  });

  testWidgets('rules of repetition in Arabic, with its counted forms', (tester) async {
    final text = await _text(tester, 'ar');
    String days(int interval) =>
        text.recurrence(Recurrence(unit: RecurrenceUnit.day, interval: interval));
    expect(
      <String>[days(1), days(2), days(3), days(11)],
      <String>['كل يوم', 'كل يومين', 'كل 3 أيام', 'كل 11 يومًا'],
    );
    String times(int count) =>
        text.recurrence(Recurrence(unit: RecurrenceUnit.month, count: count));
    expect(
      <String>[times(1), times(2), times(5), times(12)],
      <String>[
        'كل شهر، مرة واحدة فقط',
        'كل شهر، مرتان في المجموع',
        'كل شهر، 5 مرات في المجموع',
        'كل شهر، 12 مرة في المجموع',
      ],
    );
    expect(
      text.recurrence(const Recurrence(unit: RecurrenceUnit.week, weekdays: <int>{1, 3, 7})),
      'كل أسبوع: الأحد والاثنين والأربعاء',
    );
  });
}
