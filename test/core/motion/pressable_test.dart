import 'dart:ui';

import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/motion/pressable.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

const _target = Key('target');

/// The scale the pressable currently applies to its child.
double _scale(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find.descendant(of: find.byType(Pressable), matching: find.byType(Transform)).first,
  );
  return transform.transform.storage[0];
}

/// The opacity the pressable currently applies to its child.
double _opacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.descendant(of: find.byType(Pressable), matching: find.byType(Opacity)).first,
    )
    .opacity;

Widget _host({
  required Widget child,
  FeedbackService? feedback,
  MotionPolicy policy = MotionPolicy.full,
}) => MaterialApp(
  home: FeedbackScope(
    service: feedback ?? const NoopFeedbackService(),
    child: MotionPolicyScope(
      policy: policy,
      child: Center(child: child),
    ),
  ),
);

Widget _box() => const SizedBox(key: _target, width: 120, height: 60);

void main() {
  testWidgets('sinks on pointer down, before any tap is recognised', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      _host(
        child: Pressable(onPressed: () => pressed++, child: _box()),
      ),
    );
    expect(_scale(tester), 1);

    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_target)));
    // Well inside the 100 ms the tap recognizer waits before reporting a tap down.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    expect(_scale(tester), lessThan(0.995));
    expect(pressed, 0);

    await tester.pump(const Duration(milliseconds: 400));
    expect(_scale(tester), closeTo(0.97, 0.0005));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, 0.0005));
    expect(pressed, 1);
  });

  testWidgets('a drag that carries it along lets go of the press', (tester) async {
    await tester.pumpWidget(
      _host(
        child: Pressable(onPressed: () {}, child: _box()),
      ),
    );
    final start = tester.getCenter(find.byKey(_target));
    final gesture = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 40));
    // Past the slop but still over the box.
    await gesture.moveBy(const Offset(kTouchSlop + 2, 0));
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, 0.0005));
    await gesture.up();
  });

  testWidgets('the release overshoots a little, then rests at 1', (tester) async {
    await tester.pumpWidget(
      _host(
        child: Pressable(onPressed: () {}, child: _box()),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_target)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.up();
    var peak = 0.0;
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 8));
      final scale = _scale(tester);
      if (scale > peak) peak = scale;
    }
    expect(peak, greaterThan(1.0001));
    expect(peak, lessThan(1.01));
    expect(_scale(tester), closeTo(1, 0.0005));
  });

  testWidgets('plays its token on activation, once', (tester) async {
    final feedback = RecordingFeedback();
    await tester.pumpWidget(
      _host(
        feedback: feedback,
        child: Pressable(onPressed: () {}, feedback: FeedbackToken.toggleOn, child: _box()),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_target)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(feedback.played, isEmpty);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(feedback.played, <FeedbackToken>[FeedbackToken.toggleOn]);
  });

  testWidgets('plays the down token at pointer down', (tester) async {
    final feedback = RecordingFeedback();
    await tester.pumpWidget(
      _host(
        feedback: feedback,
        child: Pressable(
          onPressed: () {},
          feedback: null,
          downFeedback: FeedbackToken.press,
          child: _box(),
        ),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_target)));
    expect(feedback.played, <FeedbackToken>[FeedbackToken.press]);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(feedback.played, hasLength(1));
  });

  testWidgets('cancels when the finger leaves, and does not activate', (tester) async {
    var pressed = 0;
    final feedback = RecordingFeedback();
    final changes = <bool>[];
    await tester.pumpWidget(
      _host(
        feedback: feedback,
        child: Pressable(onPressed: () => pressed++, onPressedChanged: changes.add, child: _box()),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_target)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_scale(tester), lessThan(0.975));

    await gesture.moveBy(const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, 0.0005));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(pressed, 0);
    expect(feedback.played, isEmpty);
    expect(changes, <bool>[true, false]);
  });

  testWidgets('a scroll that takes the gesture cancels the press', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          children: <Widget>[
            Pressable(onPressed: () => pressed++, child: _box()),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_target)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_scale(tester), lessThan(1));
    await gesture.moveBy(const Offset(0, -30));
    await gesture.moveBy(const Offset(0, -30));
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, 0.0005));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(pressed, 0);
  });

  testWidgets('long press calls its handler with its own token and no tap', (tester) async {
    var pressed = 0;
    var held = 0;
    final feedback = RecordingFeedback();
    await tester.pumpWidget(
      _host(
        feedback: feedback,
        child: Pressable(onPressed: () => pressed++, onLongPress: () => held++, child: _box()),
      ),
    );
    await tester.longPress(find.byKey(_target));
    await tester.pumpAndSettle();
    expect(held, 1);
    expect(pressed, 0);
    expect(feedback.played, <FeedbackToken>[FeedbackToken.longPress]);
  });

  testWidgets('disabled: no response, no activation, announced as disabled', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        child: Pressable(onPressed: null, semanticLabel: 'Save', child: _box()),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_target)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_scale(tester), 1);
    await gesture.up();
    await tester.pumpAndSettle();

    final data = tester.getSemantics(find.byType(Pressable)).getSemanticsData();
    expect(data.label, 'Save');
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isEnabled, Tristate.isFalse);
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });

  testWidgets('is a labelled button that assistive technology can activate', (tester) async {
    final handle = tester.ensureSemantics();
    var pressed = 0;
    final feedback = RecordingFeedback();
    await tester.pumpWidget(
      _host(
        feedback: feedback,
        child: Pressable(
          onPressed: () => pressed++,
          semanticLabel: 'Add',
          selected: true,
          child: _box(),
        ),
      ),
    );
    final node = tester.getSemantics(find.byType(Pressable));
    final data = node.getSemanticsData();
    expect(data.label, 'Add');
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isEnabled, Tristate.isTrue);
    expect(data.flagsCollection.isSelected, Tristate.isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);

    tester.semantics.tap(find.semantics.byLabel('Add'));
    await tester.pumpAndSettle();
    expect(pressed, 1);
    expect(feedback.played, <FeedbackToken>[FeedbackToken.selection]);
    handle.dispose();
  });

  testWidgets('keyboard: takes focus, activates on Enter and Space, dips', (tester) async {
    var pressed = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _host(
        child: Pressable(onPressed: () => pressed++, focusNode: focus, child: _box()),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    expect(
      find.descendant(of: find.byType(Pressable), matching: find.byType(CustomPaint)),
      findsWidgets,
      reason: 'the focus ring is drawn for keyboard focus',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(_scale(tester), lessThan(0.999));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(pressed, 2);
    expect(_scale(tester), closeTo(1, 0.0005));
  });

  testWidgets('mouse: click cursor, primary button only', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      _host(
        child: Pressable(onPressed: () => pressed++, child: _box()),
      ),
    );
    final centre = tester.getCenter(find.byKey(_target));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: centre);
    await tester.pump();
    expect(
      RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
      SystemMouseCursors.click,
    );
    await mouse.removePointer();

    final secondary = await tester.startGesture(
      centre,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(_scale(tester), 1);
    await secondary.up();
    await tester.pumpAndSettle();
    expect(pressed, 0);

    final primary = await tester.startGesture(centre, kind: PointerDeviceKind.mouse);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_scale(tester), lessThan(1));
    await primary.up();
    await tester.pumpAndSettle();
    expect(pressed, 1);
  });

  testWidgets('reduced motion: no scale, a brightness change instead', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      _host(
        policy: MotionPolicy.reduced,
        child: Pressable(onPressed: () => pressed++, child: _box()),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_target)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_scale(tester), 1);
    expect(_opacity(tester), closeTo(Pressable.reducedPressedOpacity, 0.01));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_opacity(tester), closeTo(1, 0.001));
    expect(pressed, 1);
  });

  testWidgets('minimal motion: the brightness change is immediate', (tester) async {
    await tester.pumpWidget(
      _host(
        policy: MotionPolicy.minimal,
        child: Pressable(onPressed: () {}, child: _box()),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(find.byKey(_target)));
    await tester.pump();
    expect(_scale(tester), 1);
    expect(_opacity(tester), Pressable.reducedPressedOpacity);
    await gesture.up();
    await tester.pump();
    expect(_opacity(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('keeps the child state when the motion level changes', (tester) async {
    var builds = 0;
    final child = _Counted(onInit: () => builds++);
    for (final policy in <MotionPolicy>[
      MotionPolicy.full,
      MotionPolicy.reduced,
      MotionPolicy.minimal,
    ]) {
      await tester.pumpWidget(
        _host(
          policy: policy,
          child: Pressable(onPressed: () {}, child: child),
        ),
      );
    }
    expect(builds, 1);
  });
}

class _Counted extends StatefulWidget {
  const _Counted({required this.onInit});

  final VoidCallback onInit;

  @override
  State<_Counted> createState() => _CountedState();
}

class _CountedState extends State<_Counted> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => const SizedBox(width: 120, height: 60);
}
