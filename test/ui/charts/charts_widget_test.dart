import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/theme/app_typography.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/ui/charts/charts.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

List<ChartPoint> pointsOf(List<double?> values) => <ChartPoint>[
  for (var i = 0; i < values.length; i++)
    ChartPoint(
      value: values[i],
      label: 'Day $i',
      valueLabel: '${values[i] ?? 'none'}',
      axisLabel: '$i',
    ),
];

const Color color = Color(0xFF7FA2FF);
const List<double?> week = <double?>[62, 70, 55, 74, null, 72, 78];

Widget box(Widget child) => Center(child: SizedBox(width: 340, child: child));

typedef ChartBuilder = Widget Function(
  List<ChartPoint> points, {
  ValueChanged<int?>? onSelected,
  Object? visitKey,
});

Widget line(List<ChartPoint> points, {ValueChanged<int?>? onSelected, Object? visitKey}) =>
    AreaLineChart(
      points: points,
      semanticLabel: 'Adherence',
      emptyLabel: 'Nothing yet',
      goal: 60,
      onSelected: onSelected,
      visitKey: visitKey,
    );

Widget bars(List<ChartPoint> points, {ValueChanged<int?>? onSelected, Object? visitKey}) =>
    BarChart(
      points: points,
      semanticLabel: 'Adherence',
      emptyLabel: 'Nothing yet',
      onSelected: onSelected,
      visitKey: visitKey,
    );

void main() {
  for (final (name, build) in <(String, ChartBuilder)>[
    ('AreaLineChart', line),
    ('BarChart', bars),
  ]) {
    group(name, () {
      testWidgets('builds with every kind of data, in both languages', (tester) async {
        for (final language in <String>['en', 'ar']) {
          for (final values in <List<double?>>[
            <double?>[],
            <double?>[null, null],
            <double?>[5],
            <double?>[0, 0, 0],
            <double?>[4, 4, 4],
            <double?>[-3, 2, double.nan, double.infinity],
            week,
            <double?>[for (var i = 0; i < 365; i++) i % 13],
          ]) {
            await pumpApp(tester, box(build(pointsOf(values))), languageCode: language);
            await tester.pump(const Duration(milliseconds: 200));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final empty = values.every((v) => v == null);
            expect(find.text('Nothing yet'), empty ? findsOneWidget : findsNothing);
            await tester.pumpWidget(const SizedBox());
          }
        }
      });

      testWidgets('scrubbing changes the index with rate limited ticks', (tester) async {
        final seen = <int?>[];
        final services = await pumpApp(tester, box(build(pointsOf(week), onSelected: seen.add)));
        await tester.pumpAndSettle();
        final rect = tester.getRect(find.byType(name == 'BarChart' ? BarChart : AreaLineChart));
        final gesture = await tester.startGesture(Offset(rect.left + 50, rect.center.dy));
        for (var i = 0; i < 26; i++) {
          await gesture.moveBy(const Offset(10, 0));
        }
        await tester.pump();
        final played = (services.feedback as RecordingFeedback).played;
        // No time has passed: one tick, however many points were crossed.
        expect(played, <FeedbackToken>[FeedbackToken.scrubTick]);
        expect(seen.last, 6);
        expect(seen.contains(4), name == 'BarChart');
        await tester.pump(const Duration(milliseconds: 60));
        await gesture.moveBy(const Offset(-60, 0));
        expect(played, hasLength(2));
        await gesture.up();
        expect(seen.last, isNull);
        await tester.pumpAndSettle();
      });

      testWidgets('a tap reads a point, then lets go', (tester) async {
        final seen = <int?>[];
        final services = await pumpApp(tester, box(build(pointsOf(week), onSelected: seen.add)));
        await tester.pumpAndSettle();
        final rect = tester.getRect(find.byType(name == 'BarChart' ? BarChart : AreaLineChart));
        await tester.tapAt(rect.centerRight - const Offset(4, 0));
        expect(seen, <int?>[6]);
        expect((services.feedback as RecordingFeedback).played, <FeedbackToken>[
          FeedbackToken.selection,
        ]);
        await tester.pump(const Duration(seconds: 4));
        expect(seen, <int?>[6, null]);
        await tester.pumpAndSettle();
      });

      testWidgets('new data drops the selection without errors', (tester) async {
        final seen = <int?>[];
        var points = pointsOf(week);
        late StateSetter update;
        await pumpApp(
          tester,
          box(
            StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                // The caller rebuilds on every change, as a screen does.
                return build(points, onSelected: (i) => setState(() => seen.add(i)));
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        final rect = tester.getRect(find.byType(name == 'BarChart' ? BarChart : AreaLineChart));
        await tester.tapAt(rect.center);
        await tester.pump();
        expect(seen.last, isNotNull);
        // Same days, new values: still selected.
        update(() => points = pointsOf(<double?>[1, 2, 3, 4, 5, 6, 7]));
        await tester.pump(const Duration(milliseconds: 100));
        expect(seen, hasLength(1));
        update(() => points = pointsOf(<double?>[1, 2, 3]));
        await tester.pump();
        expect(seen.last, isNull);
        await tester.pump(const Duration(milliseconds: 60));
        update(() => points = pointsOf(const <double?>[]));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('describes every point', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpApp(tester, box(build(pointsOf(week))));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Adherence'), findsOneWidget);
        final node = tester.semantics.find(find.bySemanticsLabel('Adherence'));
        final labels = <String>[];
        void visit(SemanticsNode node) {
          labels.add('${node.label}=${node.value}');
          node.visitChildren((child) {
            visit(child);
            return true;
          });
        }

        visit(node);
        expect(labels, containsAll(<String>['Day 0=62.0', 'Day 4=none', 'Day 6=78.0']));
        handle.dispose();
      });
    });
  }

  testWidgets('mouse hover and arrow keys inspect the chart', (tester) async {
    final seen = <int?>[];
    await pumpApp(tester, box(line(pointsOf(week), onSelected: seen.add)));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(AreaLineChart));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(rect.centerRight - const Offset(3, 0));
    expect(seen, <int?>[6]);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(seen.last, isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(seen.last, 5);
    // Day 4 has no data; the line steps over it.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(seen.last, 3);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(seen.last, isNull);
    await tester.pumpAndSettle();
  });

  testWidgets('the entrance plays once per visit', (tester) async {
    Future<bool> animatesWhenShown() async {
      await tester.pump(const Duration(milliseconds: 16));
      final animates = tester.binding.hasScheduledFrame;
      await tester.pumpAndSettle();
      return animates;
    }

    late StateSetter update;
    var shown = true;
    await pumpApp(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return shown ? box(line(pointsOf(week), visitKey: 'a')) : const SizedBox();
        },
      ),
    );
    expect(await animatesWhenShown(), isTrue);
    update(() => shown = false);
    await tester.pumpAndSettle();
    update(() => shown = true);
    await tester.pump();
    expect(await animatesWhenShown(), isFalse);
  });

  group('RollingNumber', () {
    Future<StateSetter> pumpNumber(
      WidgetTester tester,
      num Function() value, {
      bool Function()? scrubbing,
      MotionPreference motion = MotionPreference.system,
    }) async {
      late StateSetter update;
      await pumpApp(
        tester,
        Center(
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return RollingNumber(
                value: value(),
                style: AppText.figureHero,
                scrubbing: scrubbing?.call() ?? false,
              );
            },
          ),
        ),
        languageCode: 'ar',
        services: testServices(
          settings: AppSettings(languageCode: 'ar', motion: motion),
        ),
      );
      return update;
    }

    double width(WidgetTester tester) => tester.getSize(find.byType(RollingNumber)).width;

    testWidgets('ends on the right text, also when interrupted', (tester) async {
      num value = 999;
      final update = await pumpNumber(tester, () => value);
      final narrow = width(tester);
      update(() => value = 1234.5);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(width(tester), greaterThan(narrow));
      update(() => value = -7);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      update(() => value = 1000);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('1,000'), findsOneWidget);
      final rolled = width(tester);
      await tester.pumpWidget(const SizedBox());
      await pumpNumber(tester, () => 1000);
      expect(rolled, width(tester));
      expect(tester.takeException(), isNull);
    });

    testWidgets('takes about 650 ms, and no time while scrubbing', (tester) async {
      num value = 10;
      var scrubbing = false;
      final update = await pumpNumber(tester, () => value, scrubbing: () => scrubbing);
      update(() => value = 85);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      update(() {
        value = 12345;
        scrubbing = true;
      });
      await tester.pump();
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(find.bySemanticsLabel('12,345'), findsOneWidget);
    });

    testWidgets('cross-fades quickly under reduced motion', (tester) async {
      num value = 10;
      final update = await pumpNumber(tester, () => value, motion: MotionPreference.reduced);
      update(() => value = 2000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('has a baseline and lines up with its unit', (tester) async {
      await pumpApp(
        tester,
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            RollingNumber(value: 5, rollFrom: 0, style: AppText.figureHero),
            Text('%', style: AppText.figureHeroUnit),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('5'), findsOneWidget);
    });
  });

  testWidgets('RollingClock moves on the second, only while running', (tester) async {
    final clock = FixedClock(DateTime(2026, 12, 28, 19));
    final start = clock.now().subtract(const Duration(minutes: 59, seconds: 58, milliseconds: 400));
    var running = true;
    late StateSetter update;
    await pumpApp(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return Center(
            child: RollingClock(
              elapsed: () => clock.now().difference(start),
              running: running,
              style: AppText.figureLarge,
            ),
          );
        },
      ),
    );
    Future<void> pass(Duration time) async {
      clock.advance(time);
      await tester.pump(time);
    }

    expect(find.bySemanticsLabel('00:59:58'), findsOneWidget);
    await pass(const Duration(milliseconds: 599));
    expect(find.bySemanticsLabel('00:59:58'), findsOneWidget);
    await pass(const Duration(milliseconds: 1));
    expect(find.bySemanticsLabel('00:59:59'), findsOneWidget);
    await pass(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('01:00:00'), findsOneWidget);
    update(() => running = false);
    await tester.pump();
    await pass(const Duration(seconds: 5));
    expect(find.bySemanticsLabel('01:00:00'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  group('DayStrip', () {
    testWidgets('moves on the minute and names the time in both languages', (tester) async {
      for (final (language, before, after) in <(String, String, String)>[
        ('en', 'Now 7:00 PM', 'Now 7:01 PM'),
        ('ar', 'Now 7:00 م', 'Now 7:01 م'),
      ]) {
        final clock = FixedClock(DateTime(2026, 12, 28, 19, 0, 40));
        await pumpApp(
          tester,
          box(
            DayStrip(
              date: LogicalDate(2026, 12, 28),
              day: const LogicalDay(),
              clock: clock,
              semanticLabel: 'Day',
              nowLabel: (time) => 'Now $time',
              ranges: <DayStripRange>[
                DayStripRange(
                  start: DateTime(2026, 12, 28, 18),
                  end: null,
                  color: color,
                  label: 'Study',
                ),
              ],
            ),
          ),
          languageCode: language,
        );
        String value() => tester.getSemantics(find.byType(DayStrip)).value;
        expect(value(), before);
        clock.advance(const Duration(seconds: 20));
        await tester.pump(const Duration(seconds: 20));
        expect(value(), after);
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('builds for a day that is not today and without ranges', (tester) async {
      await pumpApp(
        tester,
        box(
          DayStrip(
            date: LogicalDate(2026, 12, 20),
            day: const LogicalDay(),
            clock: FixedClock(DateTime(2026, 12, 28, 19)),
            semanticLabel: 'Day',
            nowLabel: (time) => 'Now $time',
            ranges: const <DayStripRange>[],
          ),
        ),
      );
      expect(tester.getSemantics(find.byType(DayStrip)).value, isEmpty);
    });
  });

  testWidgets('RingProgress and Sparkline build with any value', (tester) async {
    for (final value in <double>[0, 0.4, 1, 7, -1, double.nan]) {
      await pumpApp(
        tester,
        Column(
          children: <Widget>[
            RingProgress(value: value, semanticLabel: 'Goal', semanticValue: 'v'),
            Sparkline(
              values: value == 0
                  ? const <double?>[]
                  : value == 1
                  ? const <double?>[3]
                  : <double?>[value, null, 4, 4],
              semanticLabel: 'Trend',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.bySemanticsLabel('Goal'), findsOneWidget);
    expect(find.bySemanticsLabel('Trend'), findsOneWidget);
  });

  group('CalendarHeatmap', () {
    final last = LogicalDate(2026, 12, 28);
    Widget map(LogicalDate first, {ValueChanged<LogicalDate?>? onSelected, bool data = true}) =>
        box(
          CalendarHeatmap(
            first: first,
            last: last,
            today: last,
            days: <LogicalDate, HeatmapDay>{
              if (data)
                for (var i = 0; i < 300; i++)
                  last.addDays(-i): HeatmapDay(score: i % 5 / 4, goalMet: i % 5 == 4),
            },
            color: color,
            semanticLabel: 'Year',
            dayLabel: (date) => '$date',
            valueLabel: (date) => 'v',
            monthLabel: (date) => '${date.month}',
            onSelected: onSelected,
          ),
        );

    testWidgets('builds a day, a year, and a year without data', (tester) async {
      for (final language in <String>['en', 'ar']) {
        for (final widget in <Widget>[
          map(last),
          map(last.addDays(-364)),
          map(last.addDays(-364), data: false),
        ]) {
          await pumpApp(tester, widget, languageCode: language);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('tap and drag inspect days', (tester) async {
      final seen = <LogicalDate?>[];
      await pumpApp(tester, map(last.addDays(-364), onSelected: seen.add));
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.byType(CalendarHeatmap));
      await tester.tapAt(rect.bottomRight - const Offset(2, 2));
      expect(seen.single, last);
      final gesture = await tester.startGesture(rect.center);
      await gesture.moveBy(const Offset(30, 0));
      await gesture.moveBy(const Offset(12.5, 0));
      final a = seen.last!;
      await gesture.moveBy(const Offset(12.5, 0));
      expect(seen.last!.differenceInDays(a), 7);
      await gesture.up();
      expect(seen.last, isNull);
      await tester.pumpAndSettle();
    });
  });
}
