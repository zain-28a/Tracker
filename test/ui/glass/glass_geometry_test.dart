import 'dart:math' as math;

import 'package:disciline/ui/glass/glass.dart';
import 'package:disciline/ui/glass/glass_optics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('rounded rectangle', () {
    final g = const GlassRoundedShape(radius: 20).resolve(const Size(200, 80));

    test('is negative inside, zero on the rim, positive outside', () {
      expect(g.signedDistance(const Offset(100, 40)), closeTo(-40, 1e-9));
      expect(g.signedDistance(const Offset(100, 5)), closeTo(-5, 1e-9));
      expect(g.signedDistance(const Offset(100, 0)), closeTo(0, 1e-9));
      expect(g.signedDistance(const Offset(100, -7)), closeTo(7, 1e-9));
      expect(g.signedDistance(const Offset(210, 40)), closeTo(10, 1e-9));
    });

    test('rounds its corners', () {
      const center = Offset(20, 20);
      final onArc = center + Offset.fromDirection(-3 * math.pi / 4, 20);
      expect(g.signedDistance(onArc), closeTo(0, 1e-9));
      expect(g.contains(const Offset(1, 1)), isFalse);
      expect(g.contains(const Offset(8, 8)), isTrue);
    });

    test('normals point out of the glass', () {
      expect(g.normalAt(const Offset(100, 1)).dy, closeTo(-1, 1e-6));
      expect(g.normalAt(const Offset(199, 40)).dx, closeTo(1, 1e-6));
      final corner = g.normalAt(const Offset(7, 7));
      expect(corner.dx, closeTo(-math.sqrt1_2, 1e-3));
      expect(corner.dy, closeTo(-math.sqrt1_2, 1e-3));
    });

    test('a large radius makes a capsule', () {
      final capsule = const GlassRoundedShape(radius: 999).resolve(const Size(200, 80));
      expect(capsule.radius, 40);
      expect(capsule.signedDistance(const Offset(0, 40)), closeTo(0, 1e-9));
    });

    test('the outline lies on the zero of the field', () {
      for (final p in g.outline()) {
        expect(g.signedDistance(p), closeTo(0, 1e-6), reason: '$p');
      }
    });
  });

  group('bleed', () {
    final bar = GlassTopBar.shape.resolve(const Size(390, 100));

    test('an open top has no edge, and its corners are glass', () {
      expect(bar.signedDistance(const Offset(195, 0)), lessThan(-30));
      expect(bar.contains(const Offset(0.5, 0.5)), isTrue);
    });

    test('the bottom edge and corners stay', () {
      expect(bar.signedDistance(const Offset(195, 100)), closeTo(0, 1e-9));
      expect(bar.contains(const Offset(1, 99)), isFalse);
    });

    test('the optics are whole at the bottom and gone at the open side', () {
      expect(bar.opticAt(const Offset(195, 0)), 0);
      expect(bar.opticAt(const Offset(195, 99)), 1);
      final halfway = bar.opticAt(const Offset(0, 35));
      expect(halfway, inExclusiveRange(0, 1));
    });

    test('a sheet fades the other way', () {
      final sheet = const GlassRoundedShape(
        radius: 34,
        bleed: GlassBleed(bottom: true),
      ).resolve(const Size(390, 500));
      expect(sheet.opticAt(const Offset(0, 20)), 1);
      expect(sheet.opticAt(const Offset(0, 500)), 0);
      expect(sheet.contains(const Offset(1, 1)), isFalse);
      expect(sheet.contains(const Offset(1, 499)), isTrue);
    });

    test('a surface with no size still resolves', () {
      for (final shape in <GlassShape>[GlassTopBar.shape, GlassBottomBarShape.shape]) {
        expect(shape.resolve(Size.zero).signedDistance(Offset.zero).isFinite, isTrue);
      }
    });
  });

  group('cradle', () {
    const size = Size(362, 66);
    final g = GlassBottomBarShape.shape.resolve(size);
    final button = Offset(size.width / 2, GlassBottomBarShape.centerY);

    test('is concentric with the button and an even gap away', () {
      // Straight down and to both sides below the lips.
      for (final angle in <double>[0.2, 0.6, 1, math.pi / 2, 2.1, 2.9]) {
        final gap = button + Offset.fromDirection(angle, 31 + 6);
        expect(g.signedDistance(gap), closeTo(0, 0.2), reason: 'angle $angle');
      }
    });

    test('the button sits outside the glass', () {
      expect(g.contains(button), isFalse);
      expect(g.contains(button + const Offset(0, 31)), isFalse);
      expect(g.contains(button + const Offset(0, 38)), isTrue);
    });

    test('leaves the rest of the capsule alone', () {
      final plain = const GlassRoundedShape(radius: 33).resolve(size);
      for (final p in const <Offset>[Offset(60, 4), Offset(181, 64), Offset(2, 33)]) {
        expect(g.signedDistance(p), closeTo(plain.signedDistance(p), 1e-9), reason: '$p');
      }
    });

    test('flows into the top edge without a corner', () {
      final points = g.outline();
      for (var i = 0; i < points.length; i++) {
        final a = g.normalAt(points[i]), b = g.normalAt(points[(i + 1) % points.length]);
        expect(a.dx * b.dx + a.dy * b.dy, greaterThan(0.99), reason: '${points[i]}');
      }
    });

    test('the outline lies on the rim and is symmetrical', () {
      final points = g.outline();
      for (final p in points) {
        expect(g.signedDistance(p), closeTo(0, 0.02), reason: '$p');
      }
      final cradle = points.where((p) => p.dy > 1 && p.dy < 50 && (p.dx - 181).abs() < 37);
      expect(cradle, isNotEmpty);
      for (final p in cradle) {
        expect(g.signedDistance(Offset(size.width - p.dx, p.dy)), closeTo(0, 0.02));
      }
      final lowest = cradle.map((p) => p.dy).reduce(math.max);
      expect(lowest, closeTo(GlassBottomBarShape.centerY + 37, 0.1));
    });

    test('the clip path agrees with the field', () {
      final path = g.path();
      for (var y = 1.0; y < size.height; y += 3) {
        for (var x = 1.0; x < size.width; x += 3) {
          final p = Offset(x, y);
          if (g.signedDistance(p).abs() < 0.3) continue;
          expect(path.contains(p), g.contains(p), reason: '$p');
        }
      }
    });
  });

  group('optics', () {
    test('refraction peaks at the rim, falls all the way and ends at zero', () {
      expect(GlassOptics.refraction(0), closeTo(1, 0.005));
      var last = 1.01;
      for (var t = 0.0; t <= 1; t += 0.01) {
        final value = GlassOptics.refraction(t);
        expect(value, inInclusiveRange(0, 1.001));
        expect(value, lessThanOrEqualTo(last));
        last = value;
      }
      expect(GlassOptics.refraction(1), 0);
    });

    ({double white, double shade}) lightOn(GlassMaterial material, double inside, Offset normal) =>
        GlassOptics.light(
          inside: inside,
          bezel: material.bezel,
          normal: normal,
          toLight: material.light,
          rim: material.rim,
          rimSide: material.rimSide,
          haze: material.haze,
          shade: material.shade,
        );

    test('the rim shines toward the light, answers opposite, and is never an outline', () {
      const materials = <GlassMaterial>[
        GlassMaterial.topBar,
        GlassMaterial.bottomBar,
        GlassMaterial.sheet,
        GlassMaterial.toast,
      ];
      for (final material in materials) {
        double white(Offset normal, [double inside = 0]) => lightOn(material, inside, normal).white;
        final toward = material.light;
        final across = Offset(-toward.dy, toward.dx);
        expect(white(toward), greaterThan(white(-toward)));
        expect(white(-toward), greaterThan(white(across)));
        expect(white(across), lessThan(0.12), reason: 'the sides all but go out');
        expect(white(toward), lessThan(0.55), reason: 'and the best of it stays a glint');
        // A hairline: what is left 1 px in is the thickness alone.
        expect(white(toward, 1.11), lessThan(material.haze + 1e-9));
        expect(white(toward, material.bezel), closeTo(0, 1e-6));
        expect(lightOn(material, material.bezel, -toward).shade, closeTo(0, 1e-6));
      }
      expect(
        lightOn(GlassMaterial.bottomBar, 0, -GlassMaterial.bottomBar.light).shade,
        greaterThan(lightOn(GlassMaterial.bottomBar, 0, GlassMaterial.bottomBar.light).shade),
      );
    });

    test('the reflection has no hard end anywhere round a corner', () {
      var last = GlassOptics.reflection(-1);
      for (var facing = -1.0; facing <= 1; facing += 0.01) {
        final value = GlassOptics.reflection(facing);
        expect((value - last).abs(), lessThan(0.05));
        last = value;
      }
    });

    test('large surfaces shine less than small ones', () {
      expect(GlassMaterial.sheet.rim, lessThan(GlassMaterial.bottomBar.rim));
      expect(GlassMaterial.topBar.rim, lessThan(GlassMaterial.bottomBar.rim));
      expect(GlassMaterial.sheet.haze, lessThan(GlassMaterial.topBar.haze));
    });

    test('the bezel never outgrows its shape', () {
      final toast = const GlassRoundedShape(radius: 10).resolve(const Size(100, 30));
      expect(toast.fitBezel(30), 10);
      final bar = GlassBottomBarShape.shape.resolve(const Size(362, 66));
      expect(bar.fitBezel(22), 22);
    });

    test('a solidified material ends opaque', () {
      expect(GlassMaterial.sheet.solidified(0), same(GlassMaterial.sheet));
      expect(GlassMaterial.sheet.solidified(1).tint.a, 1);
      expect(GlassMaterial.sheet.solidified(1).frostedTint.a, 1);
    });
  });
}
