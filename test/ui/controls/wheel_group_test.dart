import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:disciline/ui/controls/wheel_group.dart' show WheelGroupState;
import 'package:disciline/ui/controls/wheel_lens.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget _length({String hour = 'h', String minute = 'min'}) => Center(
  child: SizedBox(
    width: 340,
    child: DurationInput(
      value: const Duration(hours: 1, minutes: 24),
      onChanged: (_) {},
      hourUnit: hour,
      minuteUnit: minute,
      hoursLabel: 'Hours',
      minutesLabel: 'Minutes',
    ),
  ),
);

double _energy(WidgetTester tester) =>
    tester.widget<WheelLens>(find.byType(WheelLens)).energy.value;

void main() {
  group('LensWarp', () {
    for (final energy in <double>[0, 1]) {
      final warp = LensWarp(height: 45, energy: energy);

      test('enlarges the middle and squeezes toward the edges ($energy)', () {
        expect(warp.show(0), 0);
        expect(warp.show(1), closeTo(LensWarp.magnification, 0.01));
        var last = 2.0;
        for (var y = 0.0; y < 60; y += 1) {
          final step = warp.show(y + 1) - warp.show(y);
          expect(step, greaterThanOrEqualTo(0), reason: 'never folds over');
          expect(step, lessThanOrEqualTo(last));
          last = step;
        }
        // The rows beside the chosen one are pressed against the edge.
        expect(warp.show(38), greaterThan(45 / 2 * 0.9));
      });

      test('there and back is the same place ($energy)', () {
        for (var d = -20.0; d <= 20; d += 2.5) {
          expect(warp.show(warp.source(d)), closeTo(d, 1e-6));
        }
      });

      test('its strips cover the lens without a gap ($energy)', () {
        expect(warp.strips.first.top, -22.5);
        expect(warp.strips.last.bottom, closeTo(22.5, 1e-9));
        for (var i = 1; i < warp.strips.length; i++) {
          expect(warp.strips[i].top, closeTo(warp.strips[i - 1].bottom, 1e-9));
          expect(warp.strips[i].from, closeTo(warp.strips[i - 1].to, 1e-9));
        }
        expect(warp.splitAt(0), 0, reason: 'no colour where the value is read');
      });
    }
  });

  for (final language in languages) {
    testWidgets('[$language] one lens spans every wheel, inset evenly in the well', (tester) async {
      final units = language == 'ar' ? ('س', 'د') : ('h', 'min');
      await pumpControl(
        tester,
        _length(hour: units.$1, minute: units.$2),
        language: language,
      );
      final well = tester.getRect(find.byType(Well));
      final lens = tester.getRect(find.byType(WheelLens));
      expect(find.byType(WheelPicker), findsNWidgets(2));
      expect(lens.left - well.left, WheelGroup.lensInset);
      expect(well.right - lens.right, WheelGroup.lensInset);
      expect(lens.center.dy, closeTo(well.center.dy, 0.01));
      expect(tester.state<WheelGroupState>(find.byType(WheelGroup)).columns, hasLength(2));
      // The units stand on the lens, beside their wheels.
      for (final unit in <String>[units.$1, units.$2]) {
        expect(lens.contains(tester.getCenter(find.text(unit).last)), isTrue, reason: unit);
      }
    });
  }

  testWidgets('the lens answers to speed and comes to rest', (tester) async {
    await pumpControl(tester, _length());
    expect(_energy(tester), 0);
    await tester.fling(find.byType(WheelPicker).last, const Offset(0, -120), 2500);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_energy(tester), greaterThan(0.2));
    await tester.pumpAndSettle(const Duration(milliseconds: 16));
    expect(_energy(tester), closeTo(0, 0.01));
  });

  testWidgets('reduced motion leaves the lens calm', (tester) async {
    await pumpControl(tester, _length(), reducedMotion: true);
    await tester.fling(find.byType(WheelPicker).last, const Offset(0, -120), 2500);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_energy(tester), 0);
    await tester.pumpAndSettle();
  });

  testWidgets('it is glass only on the refractive tier and never takes a touch', (tester) async {
    final quality = ValueNotifier<GlassQuality>(GlassQuality.solid);
    addTearDown(quality.dispose);
    var hour = 7;
    await pumpControl(
      tester,
      GlassQualityScope(
        quality: quality,
        child: StatefulBuilder(
          builder: (context, set) => TimeOfDayInput(
            value: TimeOfDay(hour: hour, minute: 38),
            onChanged: (time) => set(() => hour = time.hour),
            use24Hour: true,
            am: 'AM',
            pm: 'PM',
            hourLabel: 'Hour',
            minuteLabel: 'Minute',
            periodLabel: 'Half',
          ),
        ),
      ),
    );
    for (final (i, tier) in GlassQuality.values.indexed) {
      quality.value = tier;
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(WheelLens), matching: find.byType(GlassSurface)),
        tier == GlassQuality.refractive ? findsOneWidget : findsNothing,
      );
      // Start on the lens itself.
      await tester.drag(find.byType(WheelPicker).first, const Offset(0, -56));
      await tester.pumpAndSettle();
      expect(hour, greaterThan(7 + i), reason: tier.name);
    }
    expect(tester.takeException(), isNull);
  });
}
