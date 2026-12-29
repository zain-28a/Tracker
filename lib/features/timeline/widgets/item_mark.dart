import 'package:flutter/widgets.dart';

import '../../../core/theme/app_colors.dart';
import '../../../ui/timeline/paint/item_painter.dart';
import '../timeline_model.dart';

/// The mark of an item in the list and on its card: the same shape it has on
/// the thread, so that the two are read as one.
class ItemMark extends StatelessWidget {
  /// Creates the mark of [item]; of its deadline with [isDeadline].
  const ItemMark({super.key, required this.item, this.isDeadline = false});

  /// The item.
  final TimelineItem item;

  /// Whether it stands for the item's deadline.
  final bool isDeadline;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(24, 24), painter: _MarkPainter(_shape, item.color));

  _Shape get _shape => switch (item) {
    TaskItem(:final task) when isDeadline || (task.workDate == null && !task.isDone) =>
      _Shape.diamond,
    TaskItem(:final task) => task.isDone ? _Shape.dot : _Shape.ring,
    AppointmentItem() => _Shape.sleeve,
    LoggedItem(range: null) => _Shape.dot,
    LoggedItem() || SessionItem() || LiveItem() => _Shape.section,
  };
}

enum _Shape { ring, dot, diamond, sleeve, section }

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.shape, this.color);

  final _Shape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    RRect capsule(double w, double h) => RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: w, height: h),
      Radius.circular(h / 2),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.25
      ..color = color;
    switch (shape) {
      case _Shape.ring:
        canvas.drawCircle(center, 5.75, line);
      case _Shape.dot:
        canvas.drawCircle(center, 4.5, Paint()..color = color);
      case _Shape.diamond:
        ItemPainter.paintDiamond(canvas, center, color, 1, reach: 8);
      case _Shape.sleeve:
        canvas
          ..drawRRect(capsule(20, 13), Paint()..color = color.withValues(alpha: 0.22))
          ..drawRRect(capsule(19, 12), line..strokeWidth = 1.5);
      case _Shape.section:
        final rect = capsule(20, 9);
        canvas.drawRRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color, Color.lerp(color, AppColors.ink, 0.6)!, color],
            ).createShader(rect.outerRect),
        );
    }
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.color != color;
}
