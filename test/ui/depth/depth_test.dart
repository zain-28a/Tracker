import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/theme/app_metrics.dart';
import 'package:disciline/ui/depth/depth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../controls/harness.dart';

Widget _box(String name, [double height = 80]) =>
    SizedBox(key: ValueKey<String>(name), height: height);

Rect _rect(WidgetTester tester, String name) => tester.getRect(find.byKey(ValueKey<String>(name)));

void main() {
  for (final language in languages) {
    testWidgets('[$language] halves pair up from the reading side', (tester) async {
      await pumpControl(
        tester,
        BentoGrid(
          children: <Widget>[
            BentoItem.full(child: _box('hero')),
            BentoItem.half(child: _box('first', 60)),
            BentoItem.half(child: _box('second', 100)),
          ],
        ),
        language: language,
      );
      final hero = _rect(tester, 'hero');
      final first = _rect(tester, 'first');
      final second = _rect(tester, 'second');
      expect(hero.width, 358);
      expect(first.width, (358 - AppSpacing.tileGap) / 2);
      expect(first.top, hero.bottom + AppSpacing.tileGap);
      expect(first.height, 100, reason: 'a row is as tall as its tallest tile');
      expect(first.left < second.left, language == 'en');
      final (left, right) = language == 'en' ? (first, second) : (second, first);
      expect(right.left - left.right, AppSpacing.tileGap);
    });
  }

  testWidgets('a half with no partner takes the row', (tester) async {
    await pumpControl(
      tester,
      BentoGrid(
        children: <Widget>[
          BentoItem.half(child: _box('alone')),
          BentoItem.full(child: _box('full')),
        ],
      ),
    );
    expect(_rect(tester, 'alone').width, 358);
    expect(_rect(tester, 'full').width, 358);
  });

  testWidgets('wide screens put more tiles in a row', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final grid = BentoGrid(
      children: <Widget>[
        BentoItem.full(child: _box('a')),
        BentoItem.half(child: _box('b')),
        BentoItem.half(child: _box('c')),
        BentoItem.full(child: _box('d')),
      ],
    );
    await pumpControl(tester, grid, width: 800);
    expect(_rect(tester, 'a').width, (800 - AppSpacing.tileGap) / 2);
    expect(_rect(tester, 'c').right, _rect(tester, 'd').right);
    expect(_rect(tester, 'd').width, 800);

    await pumpControl(tester, grid, width: 1100);
    expect(_rect(tester, 'a').top, _rect(tester, 'd').top);
    expect(_rect(tester, 'd').right, _rect(tester, 'a').left + 1100);
  });

  testWidgets('a tile works with content that needs its constraints', (tester) async {
    await pumpControl(
      tester,
      BentoGrid(
        children: <Widget>[
          BentoItem.half(
            child: DepthTile(
              child: LayoutBuilder(builder: (context, c) => Text('${c.maxWidth.round()}')),
            ),
          ),
          BentoItem.half(child: _box('tall', 120)),
        ],
      ),
    );
    expect(find.text('145'), findsOneWidget);
    expect(tester.getSize(find.byType(DepthTile)).height, 120);
  });

  testWidgets('a pressed tile sinks and dims its rim, then acts', (tester) async {
    var opened = 0;
    final feedback = await pumpControl(
      tester,
      DepthTile(onPressed: () => opened++, child: const SizedBox(width: 200, height: 80)),
    );
    final painter =
        tester
                .widget<CustomPaint>(
                  find.descendant(of: find.byType(DepthTile), matching: find.byType(CustomPaint)),
                )
                .painter!
            as DepthTilePainter;
    expect(painter.press!.value, 0);
    final gesture = await tester.startGesture(tester.getCenter(find.byType(DepthTile)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(painter.press!.value, closeTo(1, 0.01));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(painter.press!.value, closeTo(0, 0.01));
    expect(opened, 1);
    expect(feedback.played, <FeedbackToken>[FeedbackToken.selection]);
  });

  testWidgets('a plain tile is not a button', (tester) async {
    await pumpControl(tester, const DepthTile(hero: true, child: Text('78')));
    expect(find.byType(PressReaction), findsNothing);
  });

  test('concentric radii', () {
    expect(Concentric.inner(26, 14), 12);
    expect(Concentric.inner(10, 14), 0);
    expect(Concentric.outer(31, 6), 37);
  });
}
