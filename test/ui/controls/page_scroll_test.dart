import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

void main() {
  late StateSetter change;
  var height = 40.0;

  Future<ScrollPosition> show(WidgetTester tester) async {
    height = 40;
    await pumpApp(
      tester,
      PageScroll(
        child: Column(
          children: <Widget>[
            StatefulBuilder(
              builder: (context, setState) {
                change = setState;
                return SizedBox(height: height);
              },
            ),
            const SizedBox(height: 1500),
          ],
        ),
      ),
    );
    return tester.state<ScrollableState>(find.byType(Scrollable)).position;
  }

  testWidgets('a pull past the top outlasts a change on the page', (tester) async {
    final position = await show(tester);
    final finger = await tester.startGesture(const Offset(200, 200));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(0, 15));
      await tester.pump(const Duration(milliseconds: 8));
    }
    final pulled = position.pixels;
    expect(pulled, lessThan(-30));
    change(() => height = 60);
    await tester.pump(const Duration(milliseconds: 8));
    expect(position.pixels, pulled);
    await finger.up();
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
  });

  testWidgets('and so does the way back', (tester) async {
    final position = await show(tester);
    await tester.drag(find.byType(PageScroll), const Offset(0, 200));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    var last = position.pixels;
    expect(last, lessThan(-20));
    for (var i = 0; i < 20; i++) {
      change(() => height = 41.0 + i);
      await tester.pump(const Duration(milliseconds: 8));
      expect(position.pixels, inInclusiveRange(last, last + 8), reason: 'no jump, frame $i');
      last = position.pixels;
    }
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
  });
}
