import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/widgets.dart';

import '../../../../core/feedback/feedback_service.dart';
import '../../../../core/motion/motion_policy.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../ui/controls/controls.dart';

/// A short list of rows that are put in order by dragging a handle.
///
/// The lifted row rises on its own dark face, neighbours make room, and each
/// place it passes gives one `dragSnap`. Assistive technology gets the same
/// moves as actions on the row.
class ReorderRows extends StatelessWidget {
  /// Creates the list. It takes the height of its rows.
  const ReorderRows({
    super.key,
    required this.itemCount,
    required this.itemKey,
    required this.itemBuilder,
    required this.onReorder,
  });

  /// How many rows there are.
  final int itemCount;

  /// The stable key of a row.
  final Key Function(int index) itemKey;

  /// Builds a row, given the handle to place in it.
  final Widget Function(BuildContext context, int index, Widget handle) itemBuilder;

  /// Moves a row; the new index counts without the moved row.
  final void Function(int from, int to) onReorder;

  @override
  Widget build(BuildContext context) {
    final feedback = FeedbackScope.of(context);
    final spatial = MotionPolicy.of(context).allowsSpatial;
    return ReorderableList(
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      onReorderItem: onReorder,
      onReorderStart: (_) => feedback.play(FeedbackToken.dragStart),
      onReorderEnd: (_) => feedback.play(FeedbackToken.dragDrop),
      proxyDecorator: (child, _, lift) => _LiftedRow(lift: lift, spatial: spatial, child: child),
      itemBuilder: (context, index) => KeyedSubtree(
        key: itemKey(index),
        child: Builder(
          builder: (row) => itemBuilder(
            row,
            index,
            _Handle(
              index: index,
              count: itemCount,
              key: ValueKey<String>('handle-$index'),
              rowHeight: () => row.size?.height ?? 0,
            ),
          ),
        ),
      ),
    );
  }
}

class _LiftedRow extends StatelessWidget {
  const _LiftedRow({required this.lift, required this.spatial, required this.child});

  final Animation<double> lift;
  final bool spatial;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: lift,
    child: Material(type: MaterialType.transparency, child: child),
    builder: (context, child) => Transform.scale(
      scale: spatial ? 1 + 0.02 * lift.value : 1,
      child: CustomPaint(
        painter: _LiftPainter(lift.value),
        // The row is no longer under another one while it floats.
        child: GroupPosition(isFirst: true, child: child!),
      ),
    ),
  );
}

class _LiftPainter extends CustomPainter {
  const _LiftPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final rect = (Offset.zero & size).deflate(2);
    canvas.saveLayer(rect.inflate(24), Paint()..color = AppColors.black.withValues(alpha: t));
    drawRaised(canvas, rect, AppRadii.field, RaisedStyle.thumb);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LiftPainter oldDelegate) => oldDelegate.t != t;
}

/// Three short lines at the end of a row. It starts the drag at once, and
/// counts the places passed.
class _Handle extends StatefulWidget {
  const _Handle({super.key, required this.index, required this.count, required this.rowHeight});

  final int index;
  final int count;
  final ValueGetter<double> rowHeight;

  @override
  State<_Handle> createState() => _HandleState();
}

class _HandleState extends State<_Handle> {
  double _startY = 0;
  double _rowHeight = 1;
  int _slot = 0;

  void _down(PointerDownEvent event) {
    _startY = event.position.dy;
    _slot = 0;
    final height = widget.rowHeight();
    _rowHeight = height > 0 ? height : 56;
  }

  void _move(PointerMoveEvent event, FeedbackService feedback) {
    final slot = ((event.position.dy - _startY) / _rowHeight).round().clamp(
      -widget.index,
      widget.count - 1 - widget.index,
    );
    if (slot == _slot) return;
    _slot = slot;
    feedback.play(FeedbackToken.dragSnap);
  }

  @override
  Widget build(BuildContext context) {
    final feedback = FeedbackScope.of(context);
    // Assistive technology moves the row by its actions, not by this handle.
    return ExcludeSemantics(
      child: Listener(
        onPointerDown: _down,
        onPointerMove: (event) => _move(event, feedback),
        child: ReorderableDragStartListener(
          index: widget.index,
          child: const MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: SizedBox.square(
              dimension: AppSizes.minTouch,
              child: CustomPaint(painter: _HandlePainter()),
            ),
          ),
        ),
      ),
    );
  }
}

class _HandlePainter extends CustomPainter {
  const _HandlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final paint = Paint()
      ..color = AppColors.faint
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final dy in const <double>[-5, 0, 5]) {
      canvas.drawLine(c.translate(-8, dy), c.translate(8, dy), paint);
    }
  }

  @override
  bool shouldRepaint(_HandlePainter oldDelegate) => false;

  @override
  bool? hitTest(Offset position) => true;
}
