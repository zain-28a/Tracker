import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void main() {
  group('NumberPadController', () {
    test('types digits, a point and decimals within its limits', () {
      final c = NumberPadController(maxDecimals: 1, maxIntegerDigits: 3);
      addTearDown(c.dispose);
      var refused = 0;
      c.rejected.addListener(() => refused++);
      expect(c.number, isNull);
      expect(c.typeDigit(0), isTrue);
      expect(c.typeDigit(5), isTrue);
      expect(c.value, '5');
      expect(c.typePoint(), isTrue);
      expect(c.typePoint(), isFalse);
      expect(c.typeDigit(2), isTrue);
      expect(c.typeDigit(3), isFalse);
      expect(c.number, 5.2);
      expect(refused, 2);
      c
        ..clear()
        ..typePoint();
      expect(c.value, '0.');
      expect(c.number, 0);
    });

    test('refuses more than its maximum', () {
      final c = NumberPadController(initial: 9, max: 100);
      addTearDown(c.dispose);
      expect(c.typeDigit(9), isTrue);
      expect(c.typeDigit(9), isFalse);
      expect(c.value, '99');
      expect(c.typePoint(), isFalse);
    });

    test('starts from a number without trailing zeros', () {
      final c = NumberPadController(initial: 1250.0, maxDecimals: 2);
      addTearDown(c.dispose);
      expect(c.value, '1250');
    });
  });

  for (final language in languages) {
    group('[$language]', () {
      testWidgets('keys type as the finger lands, 1-2-3 from the left', (tester) async {
        final c = NumberPadController(maxDecimals: 1);
        addTearDown(c.dispose);
        final feedback = await pumpControl(
          tester,
          NumberPad(controller: c, deleteLabel: 'Delete', pointLabel: 'Point'),
          language: language,
        );
        expect(tester.getCenter(find.text('1')).dx, lessThan(tester.getCenter(find.text('3')).dx));
        final gesture = await tester.startGesture(tester.getCenter(find.text('7')));
        expect(c.value, '7');
        await gesture.up();
        await tester.pump();
        expect(c.value, '7', reason: 'the release does not type again');
        // Sliding off does not take the digit back.
        final slide = await tester.startGesture(tester.getCenter(find.text('5')));
        await slide.moveBy(const Offset(0, 200));
        await slide.up();
        await tester.pumpAndSettle();
        expect(c.value, '75');
        expect(feedback.played, <FeedbackToken>[FeedbackToken.press, FeedbackToken.press]);
      });
    });
  }

  testWidgets('holding delete clears digit after digit', (tester) async {
    final c = NumberPadController(initial: 123456);
    addTearDown(c.dispose);
    await pumpControl(tester, NumberPad(controller: c, deleteLabel: 'Delete', pointLabel: 'Point'));
    final gesture = await tester.startGesture(tester.getCenter(find.bySemanticsLabel('Delete')));
    expect(c.value, '12345');
    await tester.pump(const Duration(milliseconds: 410));
    expect(c.value, '1234');
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(c.value, '');
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a whole-number pad has no point key', (tester) async {
    final c = NumberPadController();
    addTearDown(c.dispose);
    await pumpControl(tester, NumberPad(controller: c, deleteLabel: 'Delete', pointLabel: 'Point'));
    expect(find.text('.'), findsNothing);
  });

  testWidgets('a refused digit plays error and shakes the readout', (tester) async {
    final c = NumberPadController(initial: 12, maxIntegerDigits: 2);
    addTearDown(c.dispose);
    final feedback = await pumpControl(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          NumberReadout(controller: c, unit: 'ml'),
          NumberPad(controller: c, deleteLabel: 'Delete', pointLabel: 'Point'),
        ],
      ),
    );
    final rest = tester.getTopLeft(find.text('ml'));
    await tester.tap(find.text('3'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(feedback.played, <FeedbackToken>[FeedbackToken.error]);
    expect(tester.getTopLeft(find.text('ml')).dx, isNot(rest.dx));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('ml')), rest);
  });

  testWidgets('hardware keys type, delete and submit', (tester) async {
    final c = NumberPadController(maxDecimals: 1);
    addTearDown(c.dispose);
    var submitted = 0;
    await pumpControl(
      tester,
      NumberPad(
        controller: c,
        deleteLabel: 'Delete',
        pointLabel: 'Point',
        onSubmitted: () => submitted++,
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    expect(c.value, '4');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(submitted, 1);
    expect(NumberPad.digitOf('٧'), 7);
    expect(NumberPad.digitOf('a'), isNull);
  });

  testWidgets('readout groups thousands and keeps typed decimals', (tester) async {
    final semantics = tester.ensureSemantics();
    final c = NumberPadController(maxDecimals: 2);
    addTearDown(c.dispose);
    await pumpControl(
      tester,
      NumberReadout(controller: c, unit: 'g'),
      language: 'ar',
    );
    expect(find.bySemanticsLabel('0 g'), findsOneWidget);
    c.value = '12345.';
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('12,345. g'), findsOneWidget);
    semantics.dispose();
  });
}
