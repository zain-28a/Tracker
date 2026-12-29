// Pixel checks of the three tiers on a real renderer. They need Impeller:
//
//   flutter test --enable-impeller test/ui/glass/glass_render_test.dart
//
// Under the default test renderer the shader cannot run and they are skipped.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/ui/glass/glass.dart';
import 'package:disciline/ui/glass/glass_optics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const double _dpr = 2;
const Size _screen = Size(362, 120);
const Offset _barOrigin = Offset(0, 30);
const Size _bar = Size(362, 66);

/// What the screen shows, as pixels.
class _Shot {
  _Shot(this.width, this.bytes);

  final int width;
  final ByteData bytes;

  /// The red, green and blue at a logical position on screen, 0 to 255.
  List<int> at(Offset p) {
    final i = ((p.dy * _dpr).floor() * width + (p.dx * _dpr).floor()) * 4;
    return <int>[for (var c = 0; c < 3; c++) bytes.getUint8(i + c)];
  }
}

Future<_Shot> _shoot(
  WidgetTester tester, {
  required Widget backdrop,
  required GlassQuality quality,
  bool contentUnderneath = true,
  Offset slide = Offset.zero,
  GlassMaterial material = GlassMaterial.bottomBar,
  double presence = 1,
}) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: backdrop),
          Positioned(
            left: _barOrigin.dx,
            top: _barOrigin.dy,
            width: _bar.width,
            height: _bar.height,
            child: Transform.translate(
              offset: slide,
              child: GlassSurface(
                shape: GlassBottomBarShape.shape,
                material: material,
                quality: quality,
                contentUnderneath: contentUnderneath,
                presence: AlwaysStoppedAnimation<double>(presence),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  final image = await tester.runAsync(() async {
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    final image = await layer.toImage(Offset.zero & _screen * _dpr);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final shot = _Shot(image.width, bytes!);
    image.dispose();
    return shot;
  });
  return image!;
}

void main() {
  final skip = !ui.ImageFilter.isShaderFilterSupported;

  Future<void> prepare(WidgetTester tester) async {
    tester.view.devicePixelRatio = _dpr;
    tester.view.physicalSize = _screen * _dpr;
    addTearDown(tester.view.reset);
    expect(await tester.runAsync(GlassShader.load), isTrue);
  }

  const black = ColoredBox(color: Color(0xFF000000));

  testWidgets('over black, the shader and the painted light look the same', (tester) async {
    await prepare(tester);
    final shader = await _shoot(tester, backdrop: black, quality: GlassQuality.refractive);
    final painted = await _shoot(
      tester,
      backdrop: black,
      quality: GlassQuality.refractive,
      contentUnderneath: false,
    );
    final geometry = GlassBottomBarShape.shape.resolve(_bar);
    var worst = 0;
    var total = 0;
    var count = 0;
    for (var y = 0.75; y < _bar.height; y += 1) {
      for (var x = 0.75; x < _bar.width; x += 1) {
        final p = Offset(x, y);
        // The outermost pixel is antialiased by two different rasterisers.
        if (geometry.signedDistance(p) > -1) continue;
        final a = shader.at(p + _barOrigin)[0], b = painted.at(p + _barOrigin)[0];
        final difference = (a - b).abs();
        if (difference > worst) worst = difference;
        total += difference;
        count++;
      }
    }
    expect(total / count, lessThan(2), reason: 'average difference in levels of 255');
    expect(worst, lessThan(48), reason: 'largest difference in levels of 255');
  }, skip: skip);

  testWidgets('bends the backdrop inward by the refraction curve', (tester) async {
    await prepare(tester);
    // Grey rises by two levels per pixel, so a level read back is a position.
    const ramp = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF000000), Color(0xFFF0F0F0)],
        ),
      ),
    );
    const clear = GlassMaterial(
      refraction: 12,
      bezel: 22,
      blur: 0,
      tint: Color(0x00000000),
      saturation: 1,
      chroma: 0,
      rim: 0,
      rimSide: 0,
      haze: 0,
      shade: 0,
    );
    final shot = await _shoot(
      tester,
      backdrop: ramp,
      quality: GlassQuality.refractive,
      material: clear,
    );
    // A level read back is a position, less half a pixel of rounding.
    double seen(double y) => shot.at(Offset(90, y))[1] / 2 + 0.5;
    for (final inside in const <double>[2.25, 4.25, 8.25, 14.25, 30.25]) {
      final expected = clear.refraction * GlassOptics.refraction(inside / clear.bezel);
      // Down from the top edge, and up from the bottom one.
      final top = _barOrigin.dy + inside;
      final bottom = _barOrigin.dy + _bar.height - inside;
      expect(seen(top) - top, closeTo(expected, 1), reason: 'top $inside');
      expect(bottom - seen(bottom), closeTo(expected, 1), reason: 'bottom $inside');
    }
  }, skip: skip);

  testWidgets('the cradle shows the bare backdrop', (tester) async {
    await prepare(tester);
    const red = ColoredBox(color: Color(0xFFFF0000));
    for (final quality in GlassQuality.values) {
      final shot = await _shoot(tester, backdrop: red, quality: quality);
      expect(shot.at(_barOrigin + const Offset(181, 30)), <int>[255, 0, 0], reason: quality.name);
    }
  }, skip: skip);

  testWidgets('the refraction follows a transform that does not repaint', (tester) async {
    await prepare(tester);
    final still = await _shoot(tester, backdrop: black, quality: GlassQuality.refractive);
    final moved = await _shoot(
      tester,
      backdrop: black,
      quality: GlassQuality.refractive,
      slide: const Offset(0, 10),
    );
    for (final p in const <Offset>[Offset(100, 1.25), Offset(100, 33), Offset(181, 50.25)]) {
      final a = still.at(_barOrigin + p)[0];
      final b = moved.at(_barOrigin + p + const Offset(0, 10))[0];
      expect(b, closeTo(a, 3), reason: '$p');
    }
  }, skip: skip);

  // Without Impeller this still checks the frosted and the solid tier.
  testWidgets('half present is half way between the screen and the glass', (tester) async {
    tester.view.devicePixelRatio = _dpr;
    tester.view.physicalSize = _screen * _dpr;
    addTearDown(tester.view.reset);
    await tester.runAsync(GlassShader.load);
    const red = ColoredBox(color: Color(0xFFFF0000));
    const middle = Offset(90, 33);
    for (final quality in GlassQuality.values) {
      if (skip && quality == GlassQuality.refractive) continue;
      for (final material in const <GlassMaterial>[GlassMaterial.bottomBar, GlassMaterial.toast]) {
        Future<List<int>> at(double presence) async => (await _shoot(
          tester,
          backdrop: red,
          quality: quality,
          material: material,
          presence: presence,
        )).at(_barOrigin + middle);
        final bare = await at(0), half = await at(0.5), whole = await at(1);
        expect(bare, <int>[255, 0, 0]);
        for (var c = 0; c < 3; c++) {
          // Tint and backdrop fade as two layers, so half way is not exact.
          expect(half[c], closeTo((bare[c] + whole[c]) / 2, 34), reason: '${quality.name} $c');
        }
        expect(half[0], greaterThan(whole[0]), reason: quality.name);
      }
    }
  });
}
