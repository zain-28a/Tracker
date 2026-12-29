import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/time/clock.dart';
import 'package:disciline/ui/timeline/back_to_now_pill.dart';
import 'package:disciline/ui/timeline/timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';
import 'gallery/sample_data.dart';
import 'gallery/sample_strings.dart';

/// Two hours before now a finished task, two hours after it an open one.
TimelineData _pair() => TimelineData(
  points: [
    TimelinePoint(
      id: 'done',
      title: 'Done',
      kind: TimelinePointKind.task,
      start: sampleNow.subtract(const Duration(hours: 2)),
      completedAt: sampleNow.subtract(const Duration(hours: 2)),
    ),
    TimelinePoint(
      id: 'open',
      title: 'Open',
      kind: TimelinePointKind.task,
      start: sampleNow.add(const Duration(hours: 2)),
    ),
  ],
);

void main() {
  late TimelineController controller;
  late RecordingFeedback feedback;

  setUp(() {
    controller = TimelineController();
    feedback = RecordingFeedback();
  });
  tearDown(() => controller.dispose());

  Future<void> pump(
    WidgetTester tester, {
    TimelineData? data,
    ValueChanged<String?>? onSelect,
    ValueChanged<List<String>>? onGroup,
    void Function(String, DateTime)? onReschedule,
    void Function(String, DateTime, DateTime)? onStretch,
    bool opens = false,
    VoidCallback? onPage,
    TimelineLevel level = TimelineLevel.hours,
    MotionLevel motion = MotionLevel.full,
    bool? asList,
    bool arabic = false,
    Size size = const Size(400, 800),
    double textScale = 1,
    EdgeInsets insets = EdgeInsets.zero,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
          child: FeedbackScope(
            service: feedback,
            child: MotionPolicyScope(
              policy: MotionPolicy(motion),
              child: Material(
                color: Colors.black,
                child: GestureDetector(
                  onHorizontalDragStart: onPage == null ? null : (_) => onPage(),
                  child: TimelineView(
                    data: data ?? _pair(),
                    strings: arabic ? arabicStrings : englishStrings,
                    clock: FixedClock(sampleNow),
                    controller: controller,
                    initialLevel: level,
                    onSelect: onSelect,
                    onGroup: onGroup,
                    onReschedule: onReschedule,
                    onStretch: onStretch,
                    opens: opens,
                    asList: asList,
                    insets: insets,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double msAt(double x, [double width = 400]) {
    final (from, to) = controller.visibleRange!;
    final span = to.difference(from).inMilliseconds;
    return from.millisecondsSinceEpoch + span * x / width;
  }

  double xOf(DateTime at, [double width = 400]) {
    final (from, to) = controller.visibleRange!;
    return at.difference(from).inMilliseconds / to.difference(from).inMilliseconds * width;
  }

  double span() {
    final (from, to) = controller.visibleRange!;
    return to.difference(from).inMilliseconds.toDouble();
  }

  final openAt = sampleNow.add(const Duration(hours: 2));

  /// The height of the thread in a view of 800 without insets.
  const threadY = 440.0;

  testWidgets('a pinch keeps the instant between the fingers in place', (tester) async {
    await pump(tester);
    for (final scale in [3.0, 0.3, 0.02, 40.0]) {
      const y = 600.0;
      final a = await tester.startGesture(const Offset(180, y), pointer: 7);
      final b = await tester.startGesture(const Offset(220, y), pointer: 8);
      // Past the slop first, so that the hold is known.
      await a.moveTo(const Offset(140, y));
      await b.moveTo(const Offset(260, y));
      await tester.pump();
      final before = msAt(200);
      final spanBefore = span();
      for (var i = 1; i <= 20; i++) {
        final half = 60 * math.pow(scale.clamp(0.05, 3.2), i / 20);
        await a.moveTo(Offset(200 - half.toDouble(), y));
        await b.moveTo(Offset(200 + half.toDouble(), y));
        await tester.pump(const Duration(milliseconds: 16));
        final drift = (msAt(200) - before).abs() / span() * 400;
        expect(drift, lessThan(0.6), reason: 'scale $scale, step $i');
      }
      expect(span(), scale > 1 ? lessThan(spanBefore) : greaterThan(spanBefore));
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a drag pans, coasts, and stops when caught', (tester) async {
    await pump(tester);
    final before = msAt(200);
    await tester.flingFrom(const Offset(100, 600), const Offset(150, 0), 1500);
    final released = msAt(200);
    expect(released, lessThan(before));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 60));
    final coasting = msAt(200);
    expect(coasting, lessThan(released));
    final finger = await tester.startGesture(const Offset(200, 600));
    await finger.moveBy(const Offset(30, 0));
    await tester.pump();
    final caught = msAt(200);
    await tester.pump(const Duration(milliseconds: 300));
    expect(msAt(200), caught);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a tap selects, the ground lets go', (tester) async {
    final chosen = <String?>[];
    await pump(tester, onSelect: chosen.add);
    await tester.tapAt(Offset(xOf(openAt), threadY));
    await tester.pumpAndSettle();
    expect(controller.selectedId, 'open');
    await tester.tapAt(const Offset(200, 700));
    await tester.pumpAndSettle();
    expect(controller.selectedId, isNull);
    expect(chosen, ['open', null]);
    expect(feedback.played, [FeedbackToken.selection]);
  });

  testWidgets('a tapped group comes apart', (tester) async {
    await pump(tester, level: TimelineLevel.month);
    final before = span();
    await tester.tapAt(Offset(xOf(sampleNow) + 19, threadY));
    await tester.pumpAndSettle();
    expect(span(), lessThan(before / 10));
    expect(controller.selectedId, isNull);
  });

  testWidgets('a group that cannot part is handed over whole', (tester) async {
    List<String>? group;
    await pump(
      tester,
      data: TimelineData(
        points: [
          for (var i = 0; i < 7; i++)
            TimelinePoint(
              id: 'same$i',
              title: 'Same $i',
              kind: TimelinePointKind.appointment,
              start: openAt,
            ),
        ],
      ),
      onGroup: (ids) => group = ids,
    );
    await tester.tapAt(Offset(xOf(openAt), threadY));
    await tester.pumpAndSettle();
    expect(group, hasLength(7));
  });

  testWidgets('a long press moves an open task in steps', (tester) async {
    (String, DateTime)? moved;
    await pump(tester, onReschedule: (id, start) => moved = (id, start));
    final from = Offset(xOf(openAt), threadY);
    final finger = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 600));
    expect(feedback.played, contains(FeedbackToken.dragStart));
    // An hour to the left, in small moves.
    final hour = 400 / (span() / 3600000);
    for (var i = 1; i <= 10; i++) {
      await finger.moveTo(from - Offset(hour * i / 10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(moved?.$1, 'open');
    expect(moved!.$2.difference(openAt).inMinutes, closeTo(-60, 10));
    expect(moved!.$2.minute % 5, 0);
    expect(feedback.played.where((t) => t == FeedbackToken.dragSnap), isNotEmpty);
    expect(feedback.played.last, FeedbackToken.dragDrop);
  });

  final meetingAt = sampleNow.subtract(const Duration(hours: 1, minutes: 20));
  TimelineData meeting() => TimelineData(
    points: [
      TimelinePoint(
        id: 'meeting',
        title: 'Meeting',
        kind: TimelinePointKind.appointment,
        start: meetingAt,
        end: meetingAt.add(const Duration(hours: 1)),
      ),
    ],
  );

  testWidgets('the ends of a selected appointment can be dragged', (tester) async {
    for (final (grip, minutes) in [(1, 60), (0, -30)]) {
      (String, DateTime, DateTime)? stretched;
      await pump(
        tester,
        data: meeting(),
        onReschedule: (_, _) => fail('moved instead'),
        onStretch: (id, start, end) => stretched = (id, start, end),
      );
      controller.select('meeting');
      await tester.pumpAndSettle();
      final hour = 400 / (span() / 3600000);
      final from = Offset(xOf(meetingAt.add(Duration(hours: grip))), threadY);
      final before = controller.visibleRange;
      await tester.timedDragFrom(
        from,
        Offset(hour * minutes / 60, 0),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      expect(controller.visibleRange, before);
      expect(stretched!.$1, 'meeting');
      final (_, start, end) = stretched!;
      final moved = grip == 1 ? end : start;
      final still = grip == 1 ? start : end;
      expect(still, meetingAt.add(Duration(hours: 1 - grip)));
      expect(
        moved.difference(meetingAt.add(Duration(hours: grip))).inMinutes,
        closeTo(minutes, 10),
      );
    }
  });

  testWidgets('an end never passes the other', (tester) async {
    (DateTime, DateTime)? stretched;
    await pump(tester, data: meeting(), onStretch: (_, start, end) => stretched = (start, end));
    controller.select('meeting');
    await tester.pumpAndSettle();
    final from = Offset(xOf(meetingAt.add(const Duration(hours: 1))), threadY);
    await tester.timedDragFrom(from, const Offset(-200, 0), const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(stretched!.$2.difference(stretched!.$1), const Duration(minutes: 5));
  });

  testWidgets('a logged range stays inside its bounds', (tester) async {
    final start = sampleNow.subtract(const Duration(hours: 2));
    final end = sampleNow.subtract(const Duration(hours: 1));
    DateTime? moved;
    TimelineData logged((DateTime, DateTime)? bounds) => TimelineData(
      spans: [
        TimelineSpan(
          id: 'log',
          title: 'Log',
          color: const Color(0xFF7FA2FF),
          start: start,
          end: end,
          bounds: bounds,
        ),
      ],
    );
    Future<void> carry() async {
      final finger = await tester.startGesture(Offset(xOf(start) + 20, threadY));
      await tester.pump(const Duration(milliseconds: 600));
      await finger.moveBy(const Offset(150, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await finger.up();
      await tester.pumpAndSettle();
    }

    await pump(
      tester,
      data: logged((start.subtract(const Duration(hours: 5)), sampleNow)),
      onReschedule: (_, at) => moved = at,
    );
    await carry();
    expect(moved, sampleNow.subtract(const Duration(hours: 1)));
    moved = null;
    await pump(tester, data: logged(null), onReschedule: (_, at) => moved = at);
    await carry();
    expect(moved, isNull);
  });

  testWidgets('empty time is pointed at by a tap or a long press', (tester) async {
    await pump(tester, opens: true);
    final at = sampleNow.add(const Duration(hours: 1));
    await tester.tapAt(Offset(xOf(at), threadY));
    await tester.pumpAndSettle();
    expect(controller.opening!.dateOnly, isFalse);
    expect(controller.opening!.at.difference(at).inMinutes.abs(), lessThan(10));
    // The next tap lets go.
    await tester.tapAt(const Offset(60, 700));
    await tester.pumpAndSettle();
    expect(controller.opening, isNull);
    final finger = await tester.startGesture(Offset(xOf(at), threadY));
    await tester.pump(const Duration(milliseconds: 600));
    final first = controller.opening!.at;
    await finger.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(controller.opening!.at.isAfter(first), isTrue);
    await finger.up();
    await tester.pumpAndSettle();
    expect(controller.opening, isNotNull);
    controller.select('open');
    expect(controller.opening, isNull);
  });

  testWidgets('a sideways finger on the thread never turns the page beneath', (tester) async {
    var turned = 0;
    await pump(tester, onPage: () => turned++);
    for (final pace in [2.0, 5.0, 12.0, 60.0]) {
      final before = msAt(200);
      final finger = await tester.startGesture(const Offset(300, 600));
      for (var i = 0; i < 120 / pace; i++) {
        await finger.moveBy(Offset(-pace, 0));
        await tester.pump(const Duration(milliseconds: 8));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(turned, 0, reason: 'at $pace a frame');
      expect(msAt(200), greaterThan(before));
    }
  });

  testWidgets('a list can lead the view', (tester) async {
    await pump(tester);
    var moves = 0;
    controller.moves.addListener(() => moves++);
    final at = sampleNow.add(const Duration(days: 2));
    controller.lead(at);
    expect(controller.leading!.difference(at).inSeconds.abs(), lessThan(2));
    expect(moves, greaterThan(0));
    await tester.pumpAndSettle();
  });

  testWidgets('a finished task stays where it is', (tester) async {
    var moved = false;
    await pump(tester, onReschedule: (_, _) => moved = true);
    final at = Offset(xOf(sampleNow.subtract(const Duration(hours: 2))), threadY);
    final finger = await tester.startGesture(at);
    await tester.pump(const Duration(milliseconds: 600));
    await finger.moveBy(const Offset(80, 0));
    await finger.up();
    await tester.pumpAndSettle();
    expect(moved, isFalse);
    expect(feedback.played, isEmpty);
  });

  testWidgets('a task held at the edge pulls the view along', (tester) async {
    DateTime? moved;
    await pump(tester, onReschedule: (_, start) => moved = start);
    final finger = await tester.startGesture(Offset(xOf(openAt), threadY));
    await tester.pump(const Duration(milliseconds: 600));
    await finger.moveTo(const Offset(396, threadY));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final edge = msAt(396);
    await finger.up();
    await tester.pumpAndSettle();
    expect(moved!.difference(openAt).inHours, greaterThan(4));
    expect((moved!.millisecondsSinceEpoch - edge).abs(), lessThan(1800000));
  });

  testWidgets('a task picked up near an edge waits for the finger to go there', (tester) async {
    await pump(tester, onReschedule: (_, _) {});
    controller.goTo(openAt.subtract(Duration(milliseconds: (span() * 0.45).round())));
    await tester.pumpAndSettle();
    final at = Offset(xOf(openAt), threadY);
    expect(at.dx, greaterThan(360));
    final before = controller.visibleRange;
    final finger = await tester.startGesture(at);
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(feedback.played, [FeedbackToken.dragStart]);
    expect(controller.visibleRange, before);
    await finger.moveBy(const Offset(12, 0));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.visibleRange!.$1.isAfter(before!.$1), isTrue);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('wheel pans, Ctrl and wheel zoom about the pointer', (tester) async {
    await pump(tester);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(const Offset(120, 600)));
    final before = (msAt(120), span());
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 80)));
    await tester.pump();
    expect(msAt(120), greaterThan(before.$1));
    expect(span(), closeTo(before.$2, 2));
    final panned = msAt(120);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -100)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(span(), lessThan(before.$2 * 0.9));
    expect((msAt(120) - panned).abs() / span() * 400, lessThan(0.5));
  });

  testWidgets('after a tap the keys steer it', (tester) async {
    await pump(tester);
    await tester.tapAt(const Offset(200, 700));
    await tester.pump();
    final before = (msAt(200), span());
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(msAt(200), lessThan(before.$1));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(span(), lessThan(before.$2));
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pumpAndSettle();
    expect(xOf(sampleNow), closeTo(240, 1));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(controller.selectedId, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(controller.selectedId, isNull);
  });

  testWidgets('the pill appears when now is off screen and returns to it', (tester) async {
    await pump(tester);
    expect(find.byType(BackToNowPill), findsNothing);
    controller.goTo(sampleNow.add(const Duration(days: 3)));
    await tester.pumpAndSettle();
    expect(find.byType(BackToNowPill), findsOneWidget);
    await tester.tap(find.byType(BackToNowPill));
    await tester.pumpAndSettle();
    expect(find.byType(BackToNowPill), findsNothing);
    expect(xOf(sampleNow), closeTo(240, 1));
  });

  testWidgets('the pill also appears when the window shrinks past now', (tester) async {
    await pump(tester, size: const Size(1200, 800));
    controller.goTo(sampleNow.subtract(const Duration(hours: 2, minutes: 30)));
    await tester.pumpAndSettle();
    expect(find.byType(BackToNowPill), findsNothing);
    await pump(tester);
    expect(find.byType(BackToNowPill), findsOneWidget);
  });

  testWidgets('reduced motion cross-fades, no motion jumps', (tester) async {
    await pump(tester, motion: MotionLevel.reduced);
    controller.goTo(sampleNow.add(const Duration(days: 3)));
    await tester.pump();
    expect(
      (msAt(200) - sampleNow.add(const Duration(days: 3)).millisecondsSinceEpoch).abs(),
      lessThan(1000),
    );
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    await pump(tester, motion: MotionLevel.minimal);
    controller.goToNow();
    expect(xOf(sampleNow), closeTo(240, 1));
  });

  testWidgets('it rests: nothing asks for frames when nothing moves', (tester) async {
    for (final level in TimelineLevel.values) {
      await pump(tester, data: sampleData(), level: level);
      controller.goToLevel(level);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: '$level');
    }
  });

  testWidgets('every item can be read and chosen in the list', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final arabic in [false, true]) {
      await pump(tester, asList: true, arabic: arabic);
      final summary = arabic ? 'مهمة: Open، 20:40' : 'Task: Open, 20:40';
      expect(
        tester.getSemantics(find.bySemanticsLabel(summary)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      await tester.tap(find.bySemanticsLabel(summary));
      await tester.pump();
      expect(controller.selectedId, 'open');
      controller.select(null);
      await tester.pumpAndSettle();
    }
    semantics.dispose();
  });

  testWidgets('the list opens at today, below the bar', (tester) async {
    for (final data in [sampleData(), _pair()]) {
      await pump(tester, data: data, asList: true, insets: const EdgeInsets.only(top: 90));
      final heading = tester.getTopLeft(find.text('Monday 28 December')).dy;
      expect(heading, inInclusiveRange(90, 130));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('it survives nothing to show, a sliver of room and large text', (tester) async {
    await pump(tester, data: const TimelineData());
    await pump(tester, data: sampleData(), size: const Size(40, 30));
    await pump(tester, data: sampleData(), size: const Size(700, 200), textScale: 3);
    for (final level in TimelineLevel.values) {
      controller.goToLevel(level);
      await tester.pumpAndSettle();
    }
    await pump(tester, data: const TimelineData(), asList: true);
    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
