import 'package:flutter/material.dart' show Icons;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../domain/models/tracker.dart';
import '../../../ui/controls/controls.dart';
import '../tracker_badge.dart';
import 'tracker_summary.dart';

/// A tracker in the library: its icon and colour, its name, what it measures
/// with its goal, and a button for its actions.
class TrackerRow extends StatelessWidget {
  /// Creates the row. Without [onMore] it only shows the tracker.
  const TrackerRow({
    super.key,
    required this.tracker,
    this.onPressed,
    this.onMore,
    this.subtitle,
    this.trailing,
  });

  /// The tracker.
  final Tracker tracker;

  /// Opens it.
  final VoidCallback? onPressed;

  /// Opens its actions.
  final VoidCallback? onMore;

  /// Replaces the summary as the second line.
  final String? subtitle;

  /// Replaces the actions button.
  final Widget? trailing;

  static const double _contentHeight = 50;

  @override
  Widget build(BuildContext context) {
    final row = GroupedRow(
      title: tracker.name,
      subtitle:
          subtitle ??
          trackerSummary(
            tracker,
            context.l10n,
            use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
          ),
      leading: TrackerBadge.of(tracker),
      trailing: trailing ?? const SizedBox(width: 30, height: _contentHeight),
      onPressed: onPressed,
    );
    if (trailing != null) return row;
    // The button lies over the row, not in it: pressing it must not press
    // the row as well.
    return Stack(
      children: <Widget>[
        row,
        PositionedDirectional(
          end: 2,
          top: 0,
          bottom: 0,
          child: Center(
            child: IconCircleButton(
              tone: CircleTone.plain,
              icon: const Icon(Icons.more_horiz_rounded, size: 20, color: AppColors.muted),
              semanticLabel: context.l10n.trackersMore(tracker.name),
              onPressed: onMore,
            ),
          ),
        ),
      ],
    );
  }
}

/// Adds "move up" and "move down" to what assistive technology offers on a
/// row, where dragging is not possible.
class MoveSemantics extends StatelessWidget {
  /// Wraps [child].
  const MoveSemantics({super.key, required this.child, this.onMoveUp, this.onMoveDown});

  /// The row.
  final Widget child;

  /// Moves it one place up; `null` when it is the first.
  final VoidCallback? onMoveUp;

  /// Moves it one place down; `null` when it is the last.
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
      CustomSemanticsAction(label: context.l10n.trackersMoveUp): ?onMoveUp,
      CustomSemanticsAction(label: context.l10n.trackersMoveDown): ?onMoveDown,
    },
    child: child,
  );
}

/// The icon behind a swiped row or before a menu entry.
Widget actionIcon(IconData icon, [Color color = AppColors.soft]) =>
    Icon(icon, size: AppSpacing.lg + AppSpacing.xs, color: color);
