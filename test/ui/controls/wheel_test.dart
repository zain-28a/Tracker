import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget _wheel({int initial = 0, int count = 60, bool looping = false}) => Holder<int>(
  initial: initial,
  builder: (value, set) => WheelPicker(
    itemCount: count,
    index: value,
    labelOf: (i) => '$i',
    onChanged: set,
    semanticLabel: 'Minutes',
    looping: looping,
  ),
);

/// How far the wheel is from resting exactly on a row.
double _offRow(WidgetTester tester) {
  final wheel = tester.widget<ListWheelScrollView>(find.byType(ListWheelScrollView).first);
  final rows = wheel.controller!.offset / wheel.itemExtent;
  return (rows - rows.round()).abs();
}

void main() {
  for (final language in languages) {
    testWidgets('[$language] snaps to a row and ticks for each one', (tester) async {
      final feedback = await pumpControl(tester, _wheel(initial: 10), language: language);
      final gesture = await tester.startGesture(tester.getCenter(find.byType(WheelPicker)));
      await gesture.moveBy(const Offset(0, -20));
      for (var i = 0; i < 9; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        await gesture.moveBy(const Offset(0, -10));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_offRow(tester), lessThan(0.01));
      final moved = held<int>(tester) - 10;
      expect(moved, greaterThan(0));
      expect(feedback.count(FeedbackToken.tick), moved);
    });
  }

  testWidgets('a fling is limited to one tick per 40 ms and ticks where it lands', (tester) async {
    final feedback = await pumpControl(tester, _wheel(count: 500));
    await tester.fling(find.byType(WheelPicker), const Offset(0, -150), 3000);
    await tester.pumpAndSettle(const Duration(milliseconds: 16));
    final moved = held<int>(tester);
    final ticks = feedback.count(FeedbackToken.tick);
    expect(moved, greaterThan(20));
    expect(ticks, lessThan(moved));
    expect(ticks, greaterThan(3));
    expect(_offRow(tester), lessThan(0.01));
  });

  testWidgets('a tap brings a row to the middle, arrow keys step', (tester) async {
    await pumpControl(tester, _wheel(initial: 5));
    final centre = tester.getCenter(find.byType(WheelPicker));
    await tester.tapAt(centre + const Offset(0, WheelPicker.rowHeight));
    await tester.pumpAndSettle();
    expect(held<int>(tester), 6);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(held<int>(tester), 5);
  });

  testWidgets('a looping wheel goes past its end, a plain one stops', (tester) async {
    await pumpControl(tester, _wheel(initial: 59, looping: true));
    final centre = tester.getCenter(find.byType(WheelPicker));
    await tester.tapAt(centre + const Offset(0, WheelPicker.rowHeight));
    await tester.pumpAndSettle();
    expect(held<int>(tester), 0);

    await pumpControl(tester, KeyedSubtree(key: UniqueKey(), child: _wheel(initial: 59)));
    await tester.tapAt(centre + const Offset(0, WheelPicker.rowHeight));
    await tester.pumpAndSettle();
    expect(held<int>(tester), 59);
  });

  testWidgets('follows a value set from outside without ticking', (tester) async {
    final feedback = await pumpControl(tester, _wheel(initial: 5));
    tester.state<HolderState<int>>(find.byType(Holder<int>)).set(20);
    await tester.pumpAndSettle();
    expect(held<int>(tester), 20);
    expect(_offRow(tester), lessThan(0.01));
    expect(
      tester.widget<ListWheelScrollView>(find.byType(ListWheelScrollView)).controller!.offset,
      20 * WheelPicker.rowHeight,
    );
    expect(feedback.played, isEmpty);
  });

  for (final (hour, minute) in <(String, String)>[('h', 'min'), ('س', 'د')]) {
    testWidgets('duration in $hour keeps both wheels when they turn together', (tester) async {
      await pumpControl(
        tester,
        Holder<Duration>(
          initial: const Duration(hours: 1, minutes: 20),
          builder: (value, set) => DurationInput(
            value: value,
            onChanged: set,
            hourUnit: hour,
            minuteUnit: minute,
            hoursLabel: 'Hours',
            minutesLabel: 'Minutes',
            minuteStep: 5,
          ),
        ),
        language: 'ar',
      );
      final wheels = find.byType(WheelPicker);
      const down = Offset(0, WheelPicker.rowHeight);
      // Hours come first in the direction of the units.
      final hoursLead = tester.getCenter(wheels.at(0)).dx < tester.getCenter(wheels.at(1)).dx;
      expect(hoursLead, hour == 'h');
      await tester.tapAt(tester.getCenter(wheels.at(0)) + down);
      await tester.tapAt(tester.getCenter(wheels.at(1)) + down);
      await tester.pumpAndSettle();
      expect(held<Duration>(tester), const Duration(hours: 2, minutes: 25));
    });
  }

  testWidgets('time of day: past 11 the half of the day turns too', (tester) async {
    await pumpControl(
      tester,
      Holder<TimeOfDay>(
        initial: const TimeOfDay(hour: 11, minute: 30),
        builder: (value, set) => TimeOfDayInput(
          value: value,
          onChanged: set,
          use24Hour: false,
          am: 'AM',
          pm: 'PM',
          hourLabel: 'Hour',
          minuteLabel: 'Minute',
          periodLabel: 'Half',
        ),
      ),
    );
    final wheels = find.byType(WheelPicker);
    const down = Offset(0, WheelPicker.rowHeight);
    await tester.tapAt(tester.getCenter(wheels.at(0)) + down);
    await tester.pumpAndSettle();
    expect(held<TimeOfDay>(tester), const TimeOfDay(hour: 12, minute: 30));
    final half = tester.widget<ListWheelScrollView>(find.byType(ListWheelScrollView).at(2));
    expect((half.controller! as FixedExtentScrollController).selectedItem, 1);

    // Turning the half back moves the hour by twelve and nothing else.
    await tester.tapAt(tester.getCenter(wheels.at(2)) - down);
    await tester.pumpAndSettle();
    expect(held<TimeOfDay>(tester), const TimeOfDay(hour: 0, minute: 30));
  });

  testWidgets('24-hour time has no half-day wheel', (tester) async {
    await pumpControl(
      tester,
      TimeOfDayInput(
        value: const TimeOfDay(hour: 19, minute: 5),
        onChanged: (_) {},
        use24Hour: true,
        am: 'AM',
        pm: 'PM',
        hourLabel: 'Hour',
        minuteLabel: 'Minute',
        periodLabel: 'Half',
      ),
    );
    expect(find.byType(WheelPicker), findsNWidgets(2));
    expect(find.text('19'), findsWidgets);
  });
}
