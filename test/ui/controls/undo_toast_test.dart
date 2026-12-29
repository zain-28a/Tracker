import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

class _Log {
  int undone = 0;
  int expired = 0;
}

void main() {
  Future<(UndoToastHostState, _Log)> show(
    WidgetTester tester, {
    String language = 'en',
    bool reducedMotion = false,
  }) async {
    await pumpControl(
      tester,
      const SizedBox.expand(),
      language: language,
      reducedMotion: reducedMotion,
    );
    final host = tester.state<UndoToastHostState>(find.byType(UndoToastHost));
    final log = _Log();
    host.show(
      UndoToastData(
        message: 'Deleted',
        undoLabel: 'Undo',
        onUndo: () => log.undone++,
        onExpired: () => log.expired++,
      ),
    );
    await tester.pump();
    return (host, log);
  }

  for (final language in languages) {
    testWidgets('[$language] stays six seconds, then expires once', (tester) async {
      final (_, log) = await show(tester, language: language);
      await tester.pump(const Duration(milliseconds: 5900));
      expect(find.text('Deleted'), findsOneWidget);
      expect(log.expired, 0);
      await tester.pump(const Duration(milliseconds: 200));
      expect(log.expired, 1);
      await tester.pumpAndSettle();
      expect(find.text('Deleted'), findsNothing);
      expect(log.undone, 0);
      expect(log.expired, 1);
    });

    testWidgets('[$language] undo runs once and never expires', (tester) async {
      final (_, log) = await show(tester, language: language);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 7));
      expect(log.undone, 1);
      expect(log.expired, 0);
      expect(find.text('Deleted'), findsNothing);
    });
  }

  testWidgets('the time stops while a finger rests on it', (tester) async {
    final (_, log) = await show(tester);
    await tester.pump(const Duration(seconds: 4));
    final gesture = await tester.startGesture(tester.getCenter(find.text('Deleted')));
    await tester.pump(const Duration(seconds: 20));
    expect(log.expired, 0);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1900));
    expect(log.expired, 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(log.expired, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('the time stops while the mouse is over it', (tester) async {
    final (_, log) = await show(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Deleted')));
    await tester.pump(const Duration(seconds: 20));
    expect(log.expired, 0);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    await tester.pump(const Duration(seconds: 7));
    expect(log.expired, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('a second toast replaces the first, which expires', (tester) async {
    final (host, log) = await show(tester);
    await tester.pump(const Duration(seconds: 3));
    host.show(UndoToastData(message: 'Archived', undoLabel: 'Undo', onUndo: () {}));
    await tester.pump();
    expect(log.expired, 1);
    expect(find.text('Deleted'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Archived'), findsOneWidget, reason: 'it has its own six seconds');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Archived'), findsNothing);
  });

  testWidgets('a flick down dismisses it, a flick up does not', (tester) async {
    final (_, log) = await show(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.fling(find.text('Deleted'), const Offset(0, -40), 600);
    await tester.pump(const Duration(milliseconds: 500));
    expect(log.expired, 0);
    await tester.fling(find.text('Deleted'), const Offset(0, 40), 600);
    await tester.pumpAndSettle();
    expect(log.expired, 1);
    expect(find.text('Deleted'), findsNothing);
  });

  testWidgets('keeps real time when the system removes animations', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final (_, log) = await show(tester);
    await tester.pump(const Duration(milliseconds: 5900));
    expect(log.expired, 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(log.expired, 1);
    await tester.pump();
    expect(find.text('Deleted'), findsNothing, reason: 'it leaves at once');
  });

  testWidgets('waits for a screen reader', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      accessibleNavigation: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final (host, log) = await show(tester);
    await tester.pump(const Duration(seconds: 60));
    expect(log.expired, 0);
    host.dismiss();
    await tester.pumpAndSettle();
    expect(log.expired, 1);
  });

  testWidgets('a screen reader can dismiss it', (tester) async {
    final handle = tester.ensureSemantics();
    final (_, log) = await show(tester);
    await tester.pump(const Duration(milliseconds: 100));
    final node = tester.getSemantics(find.text('Deleted'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.dismiss), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.dismiss);
    await tester.pumpAndSettle();
    expect(log.expired, 1);
    handle.dispose();
  });

  testWidgets('tells the content how much it covers while it is there', (tester) async {
    var room = 0.0;
    await pumpControl(
      tester,
      Builder(
        builder: (context) {
          room = UndoToastHost.clearanceOf(context);
          return const SizedBox.expand();
        },
      ),
    );
    expect(room, 0);
    final host = tester.state<UndoToastHostState>(find.byType(UndoToastHost));
    host.show(UndoToastData(message: 'Deleted', undoLabel: 'Undo', onUndo: () {}));
    await tester.pump();
    final line = tester.getSize(
      find.ancestor(of: find.text('Deleted'), matching: find.byType(CustomPaint)).first,
    );
    expect(room, greaterThanOrEqualTo(line.height));
    host.dismiss();
    await tester.pump();
    expect(room, 0);
  });
}
