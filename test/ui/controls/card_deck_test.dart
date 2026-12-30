import 'dart:typed_data';

import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

class _Deck extends StatefulWidget {
  const _Deck({super.key, required this.ids, this.top = 0});

  final List<String> ids;

  /// The room above the deck.
  final double top;

  @override
  State<_Deck> createState() => _DeckState();
}

class _DeckState extends State<_Deck> {
  late List<String> ids = widget.ids;
  int index = 0;

  void set(List<String> next, int front) => setState(() {
    ids = next;
    index = front;
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.only(top: widget.top),
    child: SizedBox(
      height: 2000,
      child: Align(
        alignment: Alignment.topCenter,
        child: CardDeck(
          ids: ids,
          index: index,
          onChanged: (i) => setState(() => index = i),
          colorOf: (_) => const Color(0xFF62D2A2),
          placeLabel: (place, count) => '$place of $count',
          backBuilder: (_) => const DepthTile(child: SizedBox.expand()),
          cardBuilder: (_, i) => DepthTile(child: SizedBox(height: 60, child: Text(ids[i]))),
        ),
      ),
    ),
  );
}

void main() {
  final key = GlobalKey<_DeckState>();

  Future<void> show(
    WidgetTester tester,
    List<String> ids, {
    bool reducedMotion = false,
    double top = 0,
  }) => pumpControl(
    tester,
    _Deck(key: key, ids: ids, top: top),
    reducedMotion: reducedMotion,
  );

  double top(WidgetTester tester, String card) => tester.getTopLeft(find.text(card)).dy;
  double scrolled(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

  testWidgets('one card is only that card, and the page scrolls through it', (tester) async {
    await show(tester, <String>['a']);
    expect(tester.getSize(find.byType(CardDeck)).height, 60 + 28);
    expect(
      find.descendant(of: find.byType(CardDeck), matching: find.byType(GestureDetector)),
      findsNothing,
    );
    await tester.drag(find.text('a'), const Offset(0, -100));
    expect(scrolled(tester), greaterThan(0));
  });

  testWidgets('the front card follows the finger, and can be caught on its way', (tester) async {
    await show(tester, <String>['a', 'b', 'c']);
    final rest = top(tester, 'a');
    final finger = await tester.startGesture(tester.getCenter(find.text('a')));
    await finger.moveBy(const Offset(0, -20));
    final before = top(tester, 'a');
    await finger.moveBy(const Offset(0, -20));
    await tester.pump();
    expect(top(tester, 'a') - before, closeTo(-20, 2));
    expect(find.text('b'), findsOneWidget, reason: 'the next one rises beneath it');
    await finger.moveBy(const Offset(0, 38));
    await finger.up();
    await tester.pumpAndSettle();
    expect(top(tester, 'a'), closeTo(rest, 0.01));
    expect(key.currentState!.index, 0);

    await tester.fling(find.text('a'), const Offset(0, -70), 800);
    await tester.pump(const Duration(milliseconds: 60));
    expect(key.currentState!.index, 1);
    final caught = await tester.startGesture(tester.getCenter(find.byType(CardDeck)));
    await caught.moveBy(const Offset(0, 30));
    await tester.pump();
    final held = top(tester, 'b');
    await tester.pump(const Duration(milliseconds: 200));
    expect(top(tester, 'b'), held, reason: 'it stays under the finger');
    await caught.up();
    await tester.pumpAndSettle();
    expect(scrolled(tester), 0, reason: 'the page beneath kept still');
  });

  testWidgets('one swipe turns by one card, however far and fast', (tester) async {
    await show(tester, <String>['a', 'b', 'c']);
    await tester.drag(find.byType(CardDeck), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(key.currentState!.index, 1);
    await tester.fling(find.byType(CardDeck), const Offset(0, -500), 6000);
    await tester.pumpAndSettle();
    expect(key.currentState!.index, 2);
    await tester.drag(find.byType(CardDeck), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(key.currentState!.index, 1);
  });

  testWidgets('it goes round both ways and ticks once for each card', (tester) async {
    await show(tester, <String>['a', 'b', 'c']);
    for (final expected in <int>[1, 2, 0, 1]) {
      await tester.fling(find.byType(CardDeck), const Offset(0, -70), 800);
      await tester.pumpAndSettle();
      expect(key.currentState!.index, expected);
    }
    await tester.fling(find.byType(CardDeck), const Offset(0, 70), 800);
    await tester.pumpAndSettle();
    expect(key.currentState!.index, 0);
    expect(find.text('b'), findsNothing);
  });

  testWidgets('cards that come and go leave the right one in front', (tester) async {
    await show(tester, <String>['a']);
    key.currentState!.set(<String>['b', 'a'], 0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.text('a'), findsOneWidget, reason: 'the new one comes over the old one');
    await tester.pumpAndSettle();
    expect(find.text('b'), findsOneWidget);
    expect(find.text('a'), findsNothing);
    key.currentState!.set(<String>['a'], 0);
    await tester.pumpAndSettle();
    expect(find.text('a'), findsOneWidget);
    expect(tester.getSize(find.byType(CardDeck)).height, 60 + 28);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader turns it as a value', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, <String>['a', 'b']);
    final node = tester.getSemantics(find.byType(CardDeck));
    expect(node.value, '1 of 2');
    node.owner!.performAction(node.id, SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(key.currentState!.index, 1);
    handle.dispose();
  });

  testWidgets('without motion it switches at once', (tester) async {
    await show(tester, <String>['a', 'b'], reducedMotion: true);
    await tester.fling(find.byType(CardDeck), const Offset(0, -70), 800);
    await tester.pumpAndSettle();
    expect(find.text('b'), findsOneWidget);
    expect(find.text('a'), findsNothing);
  });

  testWidgets('a card on its way out leaves nothing above the deck', (tester) async {
    await show(tester, <String>['a', 'b'], top: 150);
    final deck = tester.getRect(find.byType(CardDeck));

    // The brightest point of the screen just above the deck.
    Future<int> above() async {
      late final ByteData bytes;
      await tester.runAsync(() async {
        final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final ratio = tester.view.devicePixelRatio;
        final area = Rect.fromLTRB(deck.left, 0, deck.right, deck.top - 1);
        final image = await layer.toImage(
          Rect.fromPoints(area.topLeft * ratio, area.bottomRight * ratio),
        );
        bytes = (await image.toByteData())!;
        image.dispose();
      });
      var brightest = 0;
      for (var i = 0; i < bytes.lengthInBytes; i++) {
        if (i % 4 != 3 && bytes.getUint8(i) > brightest) brightest = bytes.getUint8(i);
      }
      return brightest;
    }

    final finger = await tester.startGesture(deck.center);
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(0, -7.3));
      await tester.pump(const Duration(milliseconds: 8));
      expect(await above(), lessThan(4), reason: 'frame $i');
    }
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a card is not built anew when it leaves the front', (tester) async {
    await show(tester, <String>['a', 'b']);
    final before = tester.element(find.text('a'));
    final finger = await tester.startGesture(tester.getCenter(find.text('a')));
    await finger.moveBy(const Offset(0, -20));
    await finger.moveBy(const Offset(0, -20));
    await tester.pump();
    expect(tester.element(find.text('a')), same(before));
    await finger.up();
    await tester.pumpAndSettle();
  });
}
