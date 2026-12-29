import 'package:flutter/widgets.dart';

import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';
import 'fading_text.dart';

/// A row that starts a task and then tells how it went: the [hint] under the
/// title gives way to the [status].
class TaskRow extends StatelessWidget {
  /// Creates a row.
  const TaskRow({
    super.key,
    required this.title,
    required this.hint,
    required this.status,
    required this.onPressed,
  });

  /// What the task does.
  final String title;

  /// Explains it while it has not run.
  final String hint;

  /// How it stands or how it ended.
  final String? status;

  /// Starts it.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => PressReaction(
    builder: (context, press, onPressedChanged) => Pressable(
      onPressed: onPressed,
      pressedScale: 0.985,
      borderRadius: AppRadii.tileInnerBorder,
      onPressedChanged: onPressedChanged,
      child: ValueListenableBuilder<double>(
        valueListenable: press,
        // The same faint light as on a GroupedRow while pressed.
        builder: (context, p, child) => ColoredBox(
          color: AppColors.ink.withValues(alpha: 0.05 * p.clamp(0.0, 1.0)),
          child: child,
        ),
        child: _content(context),
      ),
    ),
  );

  Widget _content(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: GroupPosition.isFirstOf(context)
            ? null
            : const Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(title, style: AppText.rowTitle),
            FadingText(
              status ?? hint,
              announce: status != null,
              style: status == null ? AppText.meta : AppText.meta.copyWith(color: AppColors.soft),
            ),
          ],
        ),
      ),
    ),
  );
}
