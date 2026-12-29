import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/tasks/tasks.dart';
import '../logic/task_text.dart';

/// How much a task matters: one, two or three bars that rise. White, because
/// colour belongs to the user's lists. Nothing for a task without a priority.
class PriorityMark extends StatelessWidget {
  /// Creates the mark.
  const PriorityMark(this.priority, {super.key});

  /// The priority.
  final TaskPriority priority;

  @override
  Widget build(BuildContext context) => priority == TaskPriority.none
      ? const SizedBox.shrink()
      : Semantics(
          label: TaskText.of(context).priority(priority),
          child: GeometryLtr(
            child: CustomPaint(size: const Size(13, 13), painter: _BarsPainter(priority.index)),
          ),
        );
}

class _BarsPainter extends CustomPainter {
  const _BarsPainter(this.lit);

  final int lit;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 3.0;
    final gap = (size.width - width * 3) / 2;
    for (var i = 0; i < 3; i++) {
      final height = size.height * (0.45 + 0.275 * i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * (width + gap), size.height - height, width, height),
          const Radius.circular(1.5),
        ),
        Paint()..color = i < lit ? AppColors.ink : AppColors.faint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter oldDelegate) => oldDelegate.lit != lit;
}
