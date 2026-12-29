import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/app_colors.dart';
import '../../../ui/depth/depth.dart';
import '../../../ui/glass/glass.dart';
import 'shell_pager.dart';
import 'shell_tab_layout.dart';

/// The lit pill under the open tab.
///
/// It needs nothing but the pager's position and speed and the layout of the
/// tabs, so another mark can take its place (owner decision 57). With speed it
/// stretches along its way and grows thinner; it keeps to the body of the bar,
/// so it goes round the cradle below the add button and never over it.
class ShellTabPill extends StatelessWidget {
  /// Creates the pill.
  const ShellTabPill({super.key, required this.pager, required this.layout});

  /// Where the pages stand and how fast they move.
  final ShellPagerController pager;

  /// Where the tabs are.
  final ShellTabLayout layout;

  /// The white it adds at its top, where it is brightest.
  static const double topLight = 0.17;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _PillPainter(pager: pager, layout: layout),
    ),
  );
}

class _PillPainter extends CustomPainter {
  const _PillPainter({required this.pager, required this.layout}) : super(repaint: pager);

  final ShellPagerController pager;
  final ShellTabLayout layout;

  static const double _inset = 6;

  /// How far ahead of the pages the pill runs, in seconds of its own speed. It
  /// makes the pill leave first, and swing a little past its tab as it stops.
  static const double _lead = 0.03;

  @override
  void paint(Canvas canvas, Size size) {
    final speed = pager.velocity.clamp(-9.0, 9.0);
    final mark = layout.markAt(pager.position);
    final perPage = size.width / layout.count;
    final stretch = math.min(speed.abs() * 4.5, 30.0);
    final height = size.height - _inset * 2 - stretch * 0.36;
    final rect = Rect.fromCenter(
      center: Offset(mark.center + speed * _lead * perPage, size.height / 2),
      width: mark.width - 2 + stretch,
      height: height,
    );
    final radius = height / 2;

    canvas
      ..save()
      ..clipPath(GlassBottomBarShape.shape.resolve(size).inflate(-_inset + 1.5).path());
    drawSoftRect(
      canvas,
      rect,
      math.min(radius, rect.width / 2),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            AppColors.ink.withValues(alpha: ShellTabPill.topLight),
            AppColors.ink.withValues(alpha: 0.07),
          ],
        ).createShader(rect),
    );
    drawRim(
      canvas,
      rect,
      math.min(radius, rect.width / 2),
      top: AppColors.ink.withValues(alpha: 0.26),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PillPainter oldDelegate) =>
      oldDelegate.pager != pager || oldDelegate.layout != layout;
}
