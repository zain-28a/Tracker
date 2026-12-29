import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../depth/surface_painting.dart';
import '../glass/glass_geometry.dart';
import '../glass/glass_optics.dart';
import '../glass/glass_painter.dart';
import '../glass/glass_quality.dart';
import '../glass/glass_surface.dart';
import 'wheel_group.dart';
import 'wheel_picker.dart';

/// The lens over the chosen row of a [WheelGroup].
///
/// * **Refractive:** real glass over the digits. They bend and split their
///   colours a little where they roll in and out under its edges.
/// * **Frosted:** the shader cannot run, so the lens is painted: the digits
///   under it are drawn a second time, larger in the middle and squeezed
///   together toward the edges, as a thick glass rod shows them.
/// * **Solid:** a plain raised band with the digits on it.
class WheelLens extends StatelessWidget {
  /// Creates the lens.
  const WheelLens({
    super.key,
    required this.columns,
    required this.turning,
    required this.energy,
    required this.touch,
  });

  /// The wheels under it.
  final List<WheelColumn> columns;

  /// Notifies whenever a wheel turns.
  final Listenable turning;

  /// How stirred up the lens is, 0 to 1.
  final SpringController energy;

  /// The light under a finger.
  final ValueListenable<GlassTouch> touch;

  static const GlassShape _shape = GlassRoundedShape(radius: WheelGroup.lensRadius);

  @override
  Widget build(BuildContext context) {
    final quality = GlassQualityScope.of(context);
    if (quality == GlassQuality.refractive) {
      return ListenableBuilder(
        listenable: energy,
        builder: (context, _) => GlassSurface(
          shape: _shape,
          material: GlassMaterial.wheelLens(energy.value.clamp(0.0, 1.0)),
          light: touch,
          child: const SizedBox.expand(),
        ),
      );
    }
    return _PaintedLens(
      lens: this,
      solid: quality == GlassQuality.solid,
      rowHeight: WheelPicker.rowHeightOf(context),
      scaler: MediaQuery.textScalerOf(context),
    );
  }
}

class _PaintedLens extends StatefulWidget {
  const _PaintedLens({
    required this.lens,
    required this.solid,
    required this.rowHeight,
    required this.scaler,
  });

  final WheelLens lens;
  final bool solid;
  final double rowHeight;
  final TextScaler scaler;

  @override
  State<_PaintedLens> createState() => _PaintedLensState();
}

class _PaintedLensState extends State<_PaintedLens> {
  final _Digits _digits = _Digits();
  GlassPainter? _light;

  @override
  void dispose() {
    _digits.clear();
    _light?.dispose();
    super.dispose();
  }

  /// The rim light of the lens, kept while its size stays.
  GlassPainter _lightFor(Size size) {
    final kept = _light;
    if (kept != null && kept.geometry.size == size) return kept;
    kept?.dispose();
    return _light = GlassPainter(
      geometry: WheelLens._shape.resolve(size),
      material: GlassMaterial.wheelLens(0),
    );
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _LensPainter(
        state: this,
        solid: widget.solid,
        rowHeight: widget.rowHeight,
        scaler: widget.scaler,
        repaint: Listenable.merge(<Listenable>[
          widget.lens.turning,
          widget.lens.energy,
          widget.lens.touch,
        ]),
      ),
    ),
  );
}

class _LensPainter extends CustomPainter {
  _LensPainter({
    required this.state,
    required this.solid,
    required this.rowHeight,
    required this.scaler,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final _PaintedLensState state;
  final bool solid;
  final double rowHeight;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final lens = state.widget.lens;
    final light = state._lightFor(size);
    final warp = solid
        ? null
        : LensWarp(height: size.height, energy: lens.energy.value.clamp(0.0, 1.0));

    if (solid) {
      drawRaised(canvas, rect, WheelGroup.lensRadius, RaisedStyle.thumb);
    } else {
      // The digits below give way to the ones the glass shows.
      canvas
        ..drawPath(light.path, Paint()..color = AppColors.well)
        ..drawPath(light.path, Paint()..color = light.material.tint);
    }

    canvas
      ..save()
      ..clipPath(light.path);
    final own = state.context.findRenderObject();
    for (final column in lens.columns) {
      final box = column.boxOf();
      if (box == null || !box.hasSize || own is! RenderBox) continue;
      // The wheels may be scaled down together to fit a narrow screen.
      final place = MatrixUtils.transformRect(
        box.getTransformTo(null)..leftMultiply(Matrix4.inverted(own.getTransformTo(null))),
        Offset.zero & box.size,
      );
      final scale = box.size.width == 0 ? 1.0 : place.width / box.size.width;
      _paintColumn(canvas, size, column, place.center.dx, scale, warp);
    }
    canvas.restore();

    if (!solid) {
      light
        ..paintBezelLight(canvas)
        ..paintTouch(canvas, lens.touch.value);
    }
  }

  void _paintColumn(
    Canvas canvas,
    Size size,
    WheelColumn column,
    double x,
    double scale,
    LensWarp? warp,
  ) {
    final position = column.position;
    final middle = size.height / 2;
    final first = position.floor() - 1;
    for (var row = first; row <= first + 3; row++) {
      final label = column.labelAt(row);
      if (label == null) continue;
      final offset = (row - position) * rowHeight * scale;
      final text = state._digits.of(label, _Ink.white, scaler);
      final reach = text.height * scale / 2;
      if (warp == null) {
        if (offset.abs() - reach > middle) continue;
        _paintText(canvas, text, Offset(x, middle + offset), scale, scale);
        continue;
      }
      for (final strip in warp.strips) {
        if (offset + reach < strip.from || offset - reach > strip.to) continue;
        final squeeze = (strip.bottom - strip.top) / (strip.to - strip.from);
        final wide = scale * warp.widthAt(strip.center);
        canvas
          ..save()
          ..clipRect(
            Rect.fromLTRB(0, middle + strip.top, size.width, middle + strip.bottom),
            doAntiAlias: false,
          );
        final y = middle + strip.top + (offset - strip.from) * squeeze;
        // Red is carried a little further than blue where the glass curves.
        final split = warp.splitAt(strip.center);
        if (split > 0.05) {
          final away = strip.center.sign * split;
          _paintText(
            canvas,
            state._digits.of(label, _Ink.red, scaler),
            Offset(x, y + away),
            wide,
            scale * squeeze,
          );
          _paintText(
            canvas,
            state._digits.of(label, _Ink.blue, scaler),
            Offset(x, y - away),
            wide,
            scale * squeeze,
          );
        }
        _paintText(canvas, text, Offset(x, y), wide, scale * squeeze);
        canvas.restore();
      }
    }
  }

  static void _paintText(Canvas canvas, TextPainter text, Offset center, double sx, double sy) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(sx, sy);
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LensPainter oldDelegate) =>
      oldDelegate.solid != solid ||
      oldDelegate.rowHeight != rowHeight ||
      oldDelegate.scaler != scaler;
}

/// How a glass rod [height] tall shows what turns beneath it: enlarged in the
/// middle and squeezed together toward its two edges. Plain maths.
class LensWarp {
  /// Creates the warp. With [energy], 0 to 1, the edges squeeze harder.
  LensWarp({required this.height, double energy = 0})
    : _reach = height / 2 * (1.05 - 0.035 * energy);

  /// The height of the lens.
  final double height;

  final double _reach;

  /// How much larger things are in the middle.
  static const double magnification = 1.16;

  static const int _count = 14;

  /// Where something [y] below the middle of the wheel shows in the lens.
  double show(double y) {
    final t = y * magnification / _reach;
    final e = math.exp(2 * t);
    return e.isInfinite ? _reach : _reach * (e - 1) / (e + 1);
  }

  /// The other way: what shows at [d] below the middle of the lens.
  double source(double d) {
    final t = (d / _reach).clamp(-0.9995, 0.9995);
    return _reach / magnification * 0.5 * math.log((1 + t) / (1 - t));
  }

  /// How much wider things are at [d]: less near the edges.
  double widthAt(double d) {
    final t = (d / _reach).abs().clamp(0.0, 1.0);
    return magnification - (magnification - 0.96) * t * t * t;
  }

  /// How far the colours part at [d], in pixels: only where the glass curves.
  double splitAt(double d) {
    final t = ((d / _reach).abs() - 0.55) / 0.45;
    return t <= 0 ? 0 : 0.7 * t;
  }

  /// The lens cut into thin strips, each of which shows its part of the wheel
  /// evenly.
  late final List<({double top, double bottom, double from, double to, double center})> strips =
      <({double top, double bottom, double from, double to, double center})>[
        for (var i = 0; i < _count; i++)
          () {
            final top = -height / 2 + height * i / _count;
            final bottom = top + height / _count;
            return (
              top: top,
              bottom: bottom,
              from: source(top),
              to: source(bottom),
              center: (top + bottom) / 2,
            );
          }(),
      ];
}

enum _Ink { white, red, blue }

/// The laid out digits, kept from frame to frame.
class _Digits {
  final Map<(String, _Ink), TextPainter> _painters = <(String, _Ink), TextPainter>{};
  TextScaler? _scaler;

  static const int _most = 400;

  TextPainter of(String label, _Ink ink, TextScaler scaler) {
    if (_scaler != scaler || _painters.length > _most) clear();
    _scaler = scaler;
    return _painters[(label, ink)] ??= TextPainter(
      text: TextSpan(
        text: label,
        style: AppText.figureHeroUnit.copyWith(
          color: switch (ink) {
            _Ink.white => AppColors.ink,
            _Ink.red => const Color(0x73FF3B30),
            _Ink.blue => const Color(0x733B7BFF),
          },
        ),
      ),
      textDirection: directionOfText(label),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
  }

  void clear() {
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }
}
