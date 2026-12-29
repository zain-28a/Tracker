import 'package:flutter/widgets.dart';

import '../../../../../core/motion/pressable.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_metrics.dart';
import '../../../../../ui/depth/surface_painting.dart';
import '../../../icons/tracker_glyph.dart';
import '../../../icons/tracker_mark.dart';
import '../../widgets/select_mark.dart';

/// One choice of the icon picker: a mark that rises on a disc, in the
/// tracker's colour, while it is the chosen one.
class MarkCell extends StatelessWidget {
  /// Creates a cell.
  const MarkCell({
    super.key,
    required this.mark,
    required this.label,
    required this.color,
    required this.selected,
    required this.onPressed,
  });

  /// What it offers.
  final TrackerMark mark;

  /// What a screen reader says.
  final String label;

  /// The tracker's colour.
  final Color color;

  /// Whether the tracker has this mark now.
  final bool selected;

  /// Chooses it.
  final VoidCallback onPressed;

  static const double _disc = 46;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: selected,
    semanticLabel: label,
    excludeSemantics: true,
    pressedScale: 0.9,
    borderRadius: AppRadii.pillBorder,
    child: SelectMark(
      selected: selected,
      builder: (context, t) => Center(
        child: SizedBox.square(
          dimension: _disc,
          child: CustomPaint(
            painter: _DiscPainter(t),
            child: Center(
              child: TrackerGlyph(
                iconKey: mark.key,
                size: 26,
                color: Color.lerp(AppColors.soft, color, t)!,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 * t);
    drawRaised(canvas, rect, AppRadii.pill, RaisedStyle.thumb);
  }

  @override
  bool shouldRepaint(_DiscPainter oldDelegate) => oldDelegate.t != t;
}
