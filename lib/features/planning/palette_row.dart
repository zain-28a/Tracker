import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../ui/controls/controls.dart';
import '../trackers/editor/identity/readable_color.dart' show editorPalette;
import '../trackers/editor/widgets/select_mark.dart';

/// The data colours in a row, for a list or an appointment.
class PaletteRow extends StatelessWidget {
  /// Creates the row.
  const PaletteRow({super.key, required this.color, required this.onChanged});

  /// The chosen colour.
  final Color color;

  /// Called with the tapped colour.
  final ValueChanged<Color> onChanged;

  static const int _perRow = 6;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final swatches = editorPalette.entries.toList();
      final columns = constraints.maxWidth >= swatches.length * AppSizes.minTouch
          ? swatches.length
          : _perRow;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < swatches.length; i += columns)
            Row(
              children: <Widget>[
                for (var k = i; k < i + columns; k++)
                  Expanded(
                    child: k < swatches.length
                        ? _swatch(context, swatches[k].key, swatches[k].value)
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
        ],
      );
    },
  );

  Widget _swatch(BuildContext context, String name, Color swatch) => Pressable(
    key: ValueKey<String>('palette-$name'),
    onPressed: () => onChanged(swatch),
    selected: swatch == color,
    semanticLabel: context.l10n.editorColorName(name),
    pressedScale: 0.9,
    borderRadius: AppRadii.pillBorder,
    child: SizedBox(
      height: AppSizes.minTouch,
      width: double.infinity,
      child: SelectMark(
        selected: swatch == color,
        builder: (context, t) => CustomPaint(painter: _SwatchPainter(swatch, t)),
      ),
    ),
  );
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.color, this.selected);

  final Color color;
  final double selected;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    drawLitColor(
      canvas,
      Rect.fromCircle(center: center, radius: 12 - 1.5 * selected),
      AppRadii.pill,
      color,
    );
    if (selected == 0) return;
    canvas.drawCircle(
      center,
      15,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.ink.withValues(alpha: selected),
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.selected != selected;
}
