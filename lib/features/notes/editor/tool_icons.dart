import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/app_colors.dart';
import '../../../ui/ink/ink.dart';

/// A pen, a highlighter or an eraser, drawn standing on its tip. The tip
/// carries the colour it writes in.
class ToolIcon extends StatelessWidget {
  /// Creates the icon.
  const ToolIcon(this.tool, {super.key, this.color, this.body = AppColors.ink, this.size = 24});

  /// The tool.
  final InkTool tool;

  /// The colour of the tip.
  final Color? color;

  /// The colour of the rest.
  final Color body;

  /// The side, in logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _ToolPainter(tool, color ?? body, body)),
  );
}

class _ToolPainter extends CustomPainter {
  const _ToolPainter(this.tool, this.tip, this.body);

  final InkTool tool;
  final Color tip;
  final Color body;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 24)
      ..translate(12, 12)
      ..rotate(math.pi / 5);
    final line = Paint()
      ..color = body
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = tip;
    switch (tool) {
      case InkTool.pen:
        canvas
          ..drawPath(
            Path()
              ..moveTo(-3, 4)
              ..lineTo(-3, -9)
              ..arcToPoint(const Offset(3, -9), radius: const Radius.circular(3))
              ..lineTo(3, 4)
              ..lineTo(0, 10.5)
              ..close(),
            line,
          )
          ..drawPath(
            Path()
              ..moveTo(-2, 6.4)
              ..lineTo(2, 6.4)
              ..lineTo(0, 10.6)
              ..close(),
            fill,
          )
          ..drawLine(const Offset(-3, -5.5), const Offset(3, -5.5), line);
      case InkTool.highlighter:
        canvas
          ..drawRRect(RRect.fromLTRBR(-4.2, -11, 4.2, 2.5, const Radius.circular(2.4)), line)
          ..drawPath(
            Path()
              ..moveTo(-3.2, 2.5)
              ..lineTo(-2.4, 6.5)
              ..lineTo(2.4, 6.5)
              ..lineTo(3.2, 2.5),
            line,
          )
          ..drawPath(
            Path()
              ..moveTo(-2.4, 7)
              ..lineTo(2.4, 7)
              ..lineTo(2.4, 8.8)
              ..lineTo(-2.4, 11)
              ..close(),
            fill,
          );
      case InkTool.eraser:
        canvas
          ..drawRRect(RRect.fromLTRBR(-4.6, -10, 4.6, 9, const Radius.circular(2.8)), line)
          ..drawRRect(
            RRect.fromLTRBAndCorners(
              -4.6,
              3,
              4.6,
              9,
              bottomLeft: const Radius.circular(2.8),
              bottomRight: const Radius.circular(2.8),
            ),
            Paint()..color = body,
          );
    }
  }

  @override
  bool shouldRepaint(_ToolPainter oldDelegate) =>
      oldDelegate.tool != tool || oldDelegate.tip != tip || oldDelegate.body != body;
}
