import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/pressable.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../ui/controls/controls.dart';
import '../widgets/select_mark.dart';
import 'readable_color.dart';

/// The palette of data colours, and one more place for a colour of the
/// user's own.
class ColorGrid extends StatelessWidget {
  /// Creates the grid.
  const ColorGrid({
    super.key,
    required this.color,
    required this.onChanged,
    required this.onCustom,
  });

  /// The chosen colour.
  final Color color;

  /// Called with a palette colour.
  final ValueChanged<Color> onChanged;

  /// Opens the colour mixer.
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isCustom = !editorPalette.containsValue(color);
    final cells = <Widget>[
      for (final MapEntry(key: name, value: swatch) in editorPalette.entries)
        _Swatch(
          key: ValueKey<String>('color-$name'),
          color: swatch,
          selected: swatch == color,
          label: l10n.editorColorName(name),
          onPressed: () => onChanged(swatch),
        ),
      _Swatch(
        key: const ValueKey<String>('color-custom'),
        color: isCustom ? color : null,
        selected: isCustom,
        label: l10n.editorColorCustom,
        onPressed: onCustom,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= cells.length * AppSizes.minTouch
            ? cells.length
            : cells.length ~/ 2;
        return Column(
          children: <Widget>[
            for (var i = 0; i < cells.length; i += columns)
              Row(
                children: <Widget>[
                  for (final cell in cells.skip(i).take(columns)) Expanded(child: cell),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// One colour. Without a colour it is the way to the mixer: a ring of every
/// hue round a plus.
class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.color,
    required this.selected,
    required this.label,
    required this.onPressed,
  });

  final Color? color;
  final bool selected;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: selected,
    semanticLabel: label,
    pressedScale: 0.9,
    borderRadius: AppRadii.pillBorder,
    child: SizedBox(
      height: AppSizes.minTouch,
      child: Center(
        child: SelectMark(
          selected: selected,
          builder: (context, t) => SizedBox.square(
            dimension: 34,
            child: CustomPaint(
              painter: _SwatchPainter(color: color, selected: t),
              child: color == null
                  ? const Center(child: GlyphIcon(Glyph.plus, size: 11, stroke: 1.8))
                  : null,
            ),
          ),
        ),
      ),
    ),
  );
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter({required this.color, required this.selected});

  final Color? color;
  final double selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final disc = Rect.fromCircle(center: c, radius: 13 - 1.5 * selected);
    if (color != null) {
      drawLitColor(canvas, disc, AppRadii.pill, color!);
    } else {
      canvas.drawCircle(
        c,
        11.75,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..shader = SweepGradient(
            colors: <Color>[
              for (var i = 0; i <= 12; i++)
                ReadableColor(hue: i / 12 % 1, strength: 0.8, brightness: 0.35).color,
            ],
            transform: const GradientRotation(-math.pi / 2),
          ).createShader(disc),
      );
    }
    if (selected > 0) {
      canvas.drawCircle(
        c,
        16,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.ink.withValues(alpha: selected),
      );
    }
  }

  @override
  bool shouldRepaint(_SwatchPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.selected != selected;
}
