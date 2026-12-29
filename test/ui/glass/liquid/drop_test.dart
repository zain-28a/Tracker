import 'dart:math' as math;
import 'dart:ui';

import 'package:disciline/ui/glass/liquid/drop_physics.dart';
import 'package:disciline/ui/glass/liquid/drop_shape.dart';
import 'package:flutter_test/flutter_test.dart';

const DropChannel _open = DropChannel(size: Size(362, 66));
const DropChannel _bar = DropChannel(
  size: Size(362, 66),
  obstacle: DropObstacle(center: Offset(181, 12), radius: 31, clearance: 8),
);
const double _frame = 1 / 60;

DropPhysics _at(double x, {double width = 80}) =>
    DropPhysics()..jumpTo(DropTarget(center: x, width: width));

/// Pulls [drop] to [x] at a steady pace and then waits, calling [each] after
/// every frame. Returns how many frames it took to rest.
int _pull(DropPhysics drop, double x, {double pace = 700, void Function()? each}) {
  var place = drop.center;
  for (var i = 0; i < 600; i++) {
    final step = pace * _frame;
    final left = x - place;
    final moving = left.abs() > step;
    place = moving ? place + step * left.sign : x;
    drop.advance(
      _frame,
      DropTarget(center: place, width: 80, velocity: moving ? pace * left.sign : 0),
    );
    each?.call();
    if (!moving && drop.isResting) return i;
  }
  fail('it never came to rest');
}

void main() {
  test('settles exactly on its place, in well under two seconds', () {
    final drop = _at(80);
    var furthest = 0.0;
    final frames = _pull(drop, 280, each: () => furthest = math.max(furthest, drop.center));
    expect(frames, lessThan(100));
    expect(furthest, inExclusiveRange(280.5, 300), reason: 'it runs a little past');
    expect(drop.center, 280);
    expect(<double>[drop.stretch, drop.taper, drop.lean, drop.swell, drop.energy], everyElement(0));
  });

  test('stretches with speed and swings back when it stops', () {
    double most(double pace) {
      final drop = _at(80);
      var stretch = 0.0;
      _pull(drop, 280, pace: pace, each: () => stretch = math.max(stretch, drop.stretch));
      return stretch;
    }

    expect(most(1200), greaterThan(most(250) * 1.5));
    final drop = _at(80);
    var least = 0.0;
    _pull(drop, 280, pace: 1200, each: () => least = math.min(least, drop.stretch));
    expect(least, lessThan(-0.005), reason: 'it wobbles');
  });

  test('keeps its volume in the open, whatever it does', () {
    final drop = _at(60);
    final rest = DropShape.of(drop, _open).area;
    _pull(
      drop,
      300,
      pace: 1100,
      each: () => expect(DropShape.of(drop, _open).area, closeTo(rest, rest * 0.03)),
    );
  });

  test('keeps nearly all of it under the button, and stays in one piece', () {
    for (final pace in const <double>[120, 500, 1200]) {
      final drop = _at(118);
      final rest = DropShape.of(drop, _bar).area;
      _pull(
        drop,
        244,
        pace: pace,
        each: () {
          final shape = DropShape.of(drop, _bar);
          expect(shape.areaIn(_bar) / rest, inInclusiveRange(0.85, 1.1), reason: '$pace');
          // Where it passes under the lowest point of the cradle.
          if (shape.left < 181 && shape.right > 181) {
            final t = (181 - shape.left) / (shape.right - shape.left);
            final floor = shape.middle + lerpDouble(shape.leftRadius, shape.rightRadius, t)!;
            expect(floor - (12 + 39), greaterThan(4), reason: 'the neck at $pace');
          }
        },
      );
    }
  });

  test('stays inside the bar', () {
    final drop = _at(280);
    _pull(
      drop,
      319,
      pace: 1500,
      each: () {
        final bounds = DropShape.of(drop, _open).bounds;
        expect(bounds.top, greaterThan(-1));
        expect(bounds.bottom, lessThan(67));
        expect(bounds.right, lessThan(366));
      },
    );
  });

  test('turns round in the middle without a jump', () {
    final drop = _at(80);
    for (var i = 0; i < 8; i++) {
      drop.advance(_frame, DropTarget(center: 80 + i * 14, width: 80, velocity: 840));
    }
    final place = drop.center, speed = drop.velocity;
    expect(speed, greaterThan(200));
    drop.advance(1 / 240, const DropTarget(center: 80, width: 80, velocity: -600));
    expect(drop.center, closeTo(place, 6));
    expect(drop.velocity, greaterThan(-speed));
    _pull(drop, 80);
    expect(drop.center, 80);
  });

  test('a held drop swells, rests swollen, and lets go', () {
    final drop = _at(80);
    const target = DropTarget(center: 80, width: 80);
    final before = DropShape.of(drop, _open).area;
    for (var i = 0; i < 120; i++) {
      drop.advance(_frame, target, held: true);
    }
    expect(drop.isResting, isTrue);
    expect(DropShape.of(drop, _open).area, greaterThan(before * 1.05));
    for (var i = 0; i < 120; i++) {
      drop.advance(_frame, target);
    }
    expect(drop.isResting, isTrue);
    expect(DropShape.of(drop, _open).area, closeTo(before, 0.01));
  });

  test('survives empty bars, long pauses and numbers that are none', () {
    void check(DropPhysics drop, DropChannel channel) {
      final shape = DropShape.of(drop, channel);
      for (final v in <double>[
        shape.left,
        shape.right,
        shape.leftRadius,
        shape.rightRadius,
        shape.middle,
        shape.lean,
        shape.area,
        drop.energy,
      ]) {
        expect(v.isFinite, isTrue);
      }
    }

    final drop = DropPhysics();
    check(drop, const DropChannel(size: Size.zero));
    drop.advance(_frame, const DropTarget(center: 0, width: 0));
    check(drop, const DropChannel(size: Size.zero));
    drop.advance(double.nan, const DropTarget(center: 90, width: 80));
    drop.advance(40, const DropTarget(center: 90, width: 80, velocity: 9000));
    drop.advance(_frame, const DropTarget(center: double.nan, width: 80));
    drop.advance(_frame, const DropTarget(center: 90, width: double.infinity));
    check(drop, _bar);
  });
}
