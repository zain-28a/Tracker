import 'package:flutter/widgets.dart';

import '../../core/theme/app_metrics.dart';
import '../../domain/models/tracker.dart';
import '../../ui/depth/surface_painting.dart';
import 'icons/tracker_glyph.dart';

/// A tracker's mark: its icon in its own colour, on a small raised disc.
///
/// The disc is the same black as the other raised controls, so in a list of
/// many trackers the colour stays a sign and never becomes a fill.
class TrackerBadge extends StatelessWidget {
  /// Draws the mark for an icon [iconKey] and a [color].
  const TrackerBadge({
    super.key,
    required this.iconKey,
    required this.color,
    this.size = AppSizes.roundButton,
  });

  /// The mark of [tracker].
  TrackerBadge.of(Tracker tracker, {super.key, this.size = AppSizes.roundButton})
    : iconKey = tracker.icon,
      color = Color(tracker.color);

  /// What the tracker stores as its icon (see `TrackerMark`).
  final String iconKey;

  /// The tracker's colour.
  final Color color;

  /// The diameter of the disc.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: const _DiscPainter(),
        child: TrackerGlyph(iconKey: iconKey, size: size * 0.53, color: color),
      ),
    ),
  );
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter();

  @override
  void paint(Canvas canvas, Size size) =>
      drawRaised(canvas, Offset.zero & size, AppRadii.pill, RaisedStyle.dark);

  @override
  bool shouldRepaint(_DiscPainter oldDelegate) => false;
}
