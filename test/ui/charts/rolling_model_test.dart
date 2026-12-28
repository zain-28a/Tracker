import 'package:disciline/ui/charts/rolling_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// The text a model shows at rest.
String textOf(RollingModel model) => model.reels
    .where((r) => r.presenceAt(1) > 0)
    .map((r) => r.slot.digit == null ? r.slot.text : '${r.positionAt(1).round() % r.slot.base}')
    .join();

RollingReel reel(RollingModel model, String key) =>
    model.reels.singleWhere((r) => r.slot.key == key);

void main() {
  test('numberSlots names digits by their place', () {
    final slots = numberSlots('-1,234.5%');
    expect(slots.map((s) => s.key), <String>[
      'before:-',
      'whole3',
      'group3',
      'whole2',
      'whole1',
      'whole0',
      'point',
      'part0',
      'after:%',
    ]);
    for (final text in <String>['0', '999', '12.75', '-1,000,000', '5 د', 'none', '']) {
      expect(textOf(RollingModel.still(numberSlots(text))), text);
    }
  });

  test('clockSlots rolls the tens of minutes and seconds over at six', () {
    final from = RollingModel.still(clockSlots('01:59:59'));
    final next = from.retarget(clockSlots('02:00:00'), direction: 1, t: 1);
    expect(reel(next, 'clock1').positionAt(1) - reel(next, 'clock1').positionAt(0), 1);
    expect(reel(next, 'clock0').positionAt(1) - reel(next, 'clock0').positionAt(0), 1);
    expect(reel(next, 'clock7').rolls, isFalse);
    expect(textOf(next), '02:00:00');
  });

  test('only the changing digit rolls', () {
    final next = RollingModel.still(clockSlots('01:24:10'))
        .retarget(clockSlots('01:24:11'), direction: 1, t: 1);
    expect(next.reels.where((r) => r.rolls).map((r) => r.slot.key), <String>['clock0']);
  });

  test('digits follow the direction of the change', () {
    final from = RollingModel.still(numberSlots('78'));
    final up = from.retarget(numberSlots('81'), direction: 1, t: 1);
    expect(reel(up, 'whole0').positionAt(1), 11);
    expect(reel(up, 'whole1').positionAt(1), 8);
    final down = from.retarget(numberSlots('69'), direction: -1, t: 1);
    expect(reel(down, 'whole0').positionAt(1), -1);
    expect(reel(down, 'whole1').positionAt(1), 6);
    expect(textOf(down), '69');
  });

  test('places appear and go away', () {
    final grown = RollingModel.still(numberSlots('999'))
        .retarget(numberSlots('1,000'), direction: 1, t: 1);
    expect(reel(grown, 'whole3').presenceAt(0), 0);
    expect(reel(grown, 'whole3').presenceAt(1), 1);
    expect(textOf(grown), '1,000');
    final shrunk = grown.retarget(numberSlots('7'), direction: -1, t: 1);
    expect(reel(shrunk, 'whole3').leaves, isTrue);
    expect(textOf(shrunk), '7');
    // Once gone, a place is forgotten.
    expect(shrunk.retarget(numberSlots('8'), direction: 1, t: 1).reels, hasLength(1));
  });

  test('an interrupted roll continues from what is on screen', () {
    final first = RollingModel.still(numberSlots('2'))
        .retarget(numberSlots('8'), direction: 1, t: 1);
    final second = first.retarget(numberSlots('9'), direction: 1, t: 0.5);
    expect(reel(second, 'whole0').positionAt(0), 5);
    expect(reel(second, 'whole0').positionAt(1), 9);
    final back = first.retarget(numberSlots('4'), direction: -1, t: 0.5);
    expect(reel(back, 'whole0').positionAt(1), 4);
  });

  test('never passes its target', () {
    final model = RollingModel.still(numberSlots('12'))
        .retarget(numberSlots('87'), direction: 1, t: 1);
    for (final r in model.reels) {
      var last = r.positionAt(0);
      for (var t = 0.0; t <= 1; t += 0.05) {
        expect(r.positionAt(t), inInclusiveRange(last - 1e-9, r.positionAt(1) + 1e-9));
        last = r.positionAt(t);
      }
    }
  });
}
