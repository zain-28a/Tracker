import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/app_metrics.dart';
import 'surface_painting.dart';

/// A shape cut into the surface: a black floor, a shadow under its upper edge
/// and a faint lip of light below. Tracks, fields and wheels sit in one.
class Well extends StatelessWidget {
  /// Cuts a well around [child].
  const Well({
    super.key,
    this.child,
    this.radius = AppRadii.field,
    this.padding = EdgeInsets.zero,
    this.width,
    this.height,
    this.glow,
  });

  /// What lies in the well.
  final Widget? child;

  /// The corner radius.
  final double radius;

  /// The space between the edge and [child].
  final EdgeInsetsGeometry padding;

  /// A fixed width, if any.
  final double? width;

  /// A fixed height, if any.
  final double? height;

  /// Brightens the edge as it goes from 0 to 1, for a focused field.
  final ValueListenable<double>? glow;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: CustomPaint(
      painter: WellPainter(radius: radius, glow: glow),
      foregroundPainter: WellShadePainter(radius: radius),
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Paints the floor and lip of a [Well].
class WellPainter extends CustomPainter {
  /// Creates the painter; [glow] repaints it without a rebuild.
  const WellPainter({required this.radius, this.glow}) : super(repaint: glow);

  /// The corner radius.
  final double radius;

  /// The brightness of the edge, 0 to 1.
  final ValueListenable<double>? glow;

  @override
  void paint(Canvas canvas, Size size) =>
      drawWell(canvas, Offset.zero & size, radius, glow: glow?.value ?? 0);

  @override
  bool shouldRepaint(WellPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.glow != glow;
}

/// Paints the shadow of the upper edge over the content of a [Well].
class WellShadePainter extends CustomPainter {
  /// Creates the painter.
  const WellShadePainter({required this.radius});

  /// The corner radius.
  final double radius;

  @override
  void paint(Canvas canvas, Size size) => drawWellShade(canvas, Offset.zero & size, radius);

  @override
  bool shouldRepaint(WellShadePainter oldDelegate) => oldDelegate.radius != radius;

  // The shade is light, not a surface: touches go to the content.
  @override
  bool? hitTest(Offset position) => false;
}
