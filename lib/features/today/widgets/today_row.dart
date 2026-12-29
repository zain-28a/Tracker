import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../today_format.dart';
import '../today_snapshot.dart';

/// One tracker of the day: its colour, name, value against the goal, progress
/// and a quick action. The rest of the row opens the entry sheet.
///
/// It is laid out here rather than with a `GroupedRow` because that row centres
/// its dot on the text and the track together and leaves too little room under
/// a track when the row also holds a control.
class TodayRow extends StatelessWidget {
  /// Creates the row of [item].
  const TodayRow({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onToggle,
    required this.onAddOne,
    required this.onStartTimer,
  });

  /// The tracker and its day.
  final TodayItem item;

  /// Opens the entry sheet.
  final VoidCallback onOpen;

  /// Marks a yes/no tracker done or not done.
  final ValueChanged<bool> onToggle;

  /// Adds one to a count.
  final VoidCallback onAddOne;

  /// Starts a timer.
  final VoidCallback onStartTimer;

  static const double _top = 6;
  static const double _bottom = 6;
  static const double _bottomUnderTrack = 13;

  /// The room of the dot, which the hairline and the track start after.
  static const double _indent = 20;

  @override
  Widget build(BuildContext context) {
    final reading = TodayFormat(context).row(item);
    final color = Color(item.tracker.color);
    final action = item.action;
    final toggles = action == QuickAction.toggle;
    final progress = reading.progress;

    // The row keeps room for the action, which lies over it rather than
    // inside it: a press on the action must not sink the whole row.
    final room = switch (action) {
      QuickAction.open => 0.0,
      QuickAction.toggle => AppToggle.trackSize.width,
      _ => AppSizes.roundButton,
    };
    final row = PressReaction(
      builder: (context, press, onPressedChanged) => Pressable(
        onPressed: onOpen,
        pressedScale: 0.985,
        borderRadius: AppRadii.tileInnerBorder,
        onPressedChanged: onPressedChanged,
        child: CustomPaint(
          painter: _RowLightPainter(press),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (!GroupPosition.isFirstOf(context))
                  const Padding(
                    padding: EdgeInsetsDirectional.only(start: _indent),
                    child: SizedBox(
                      height: 1,
                      width: double.infinity,
                      child: ColoredBox(color: AppColors.hairline),
                    ),
                  ),
                const SizedBox(height: _top),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
                  child: _line(reading, color, room),
                ),
                if (progress != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: _indent),
                    child: ProgressTrack(value: progress, color: color),
                  ),
                SizedBox(height: progress == null ? _bottom : _bottomUnderTrack),
              ],
            ),
          ),
        ),
      ),
    );
    if (action == QuickAction.open) return row;
    return Stack(
      children: <Widget>[
        row,
        PositionedDirectional(
          // The disc of a round button, not its touch target, meets the edge.
          end:
              AppSpacing.tilePadding -
              (toggles ? 0 : (AppSizes.minTouch - AppSizes.roundButton) / 2),
          top: _top + (GroupPosition.isFirstOf(context) ? 0 : 1),
          bottom: progress == null ? _bottom : _bottomUnderTrack + AppSizes.progressTrack,
          child: Center(child: _action(context, action, color)),
        ),
      ],
    );
  }

  Widget _line(RowReading reading, Color color, double room) => Row(
    children: <Widget>[
      ColorDot(color: color),
      const SizedBox(width: _indent - 10),
      Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              item.tracker.name,
              style: AppText.rowTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (reading.note case final note?)
              Text(note, style: AppText.meta, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      _Value(reading: reading),
      if (room > 0)
        SizedBox(width: room + AppSpacing.md)
      else
        const Padding(
          padding: EdgeInsetsDirectional.only(start: 6),
          child: GlyphIcon(Glyph.chevron, size: 14, color: AppColors.faint, stroke: 1.8),
        ),
    ],
  );

  Widget _action(BuildContext context, QuickAction action, Color color) {
    final l10n = context.l10n;
    final name = item.tracker.name;
    return switch (action) {
      QuickAction.toggle => AppToggle(
        value: item.isDone,
        color: color,
        semanticLabel: l10n.todayMarkDone(name),
        onChanged: onToggle,
      ),
      QuickAction.addOne => IconCircleButton(
        semanticLabel: l10n.todayAddOne(name),
        feedback: FeedbackToken.success,
        onPressed: onAddOne,
        icon: const GlyphIcon(Glyph.plus, size: 14, stroke: 2.2),
      ),
      QuickAction.startTimer => IconCircleButton(
        semanticLabel: l10n.todayStartTimer(name),
        // The start plays its own token, once the timer really runs.
        feedback: null,
        onPressed: onStartTimer,
        icon: const GlyphIcon(Glyph.play, size: 14),
      ),
      QuickAction.open => const SizedBox.shrink(),
    };
  }
}

/// The value at the end of a row. A figure rolls to its new total.
class _Value extends StatelessWidget {
  const _Value({required this.reading});

  final RowReading reading;

  static const double _maxWidth = 170;

  @override
  Widget build(BuildContext context) {
    final figure = reading.figure;
    final text = reading.text;
    if (figure == null) {
      if (text == null) return const SizedBox.shrink();
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Text(text, style: AppText.figureRow, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          RollingNumber(
            value: reading.amount ?? 0,
            format: (_) => figure,
            style: AppText.figureRow,
          ),
          if (reading.unit case final unit?)
            Flexible(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
                child: Text(
                  unit,
                  style: AppText.meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The row lights up a little while pressed, as every grouped row does.
class _RowLightPainter extends CustomPainter {
  const _RowLightPainter(this.press) : super(repaint: press);

  final ValueListenable<double> press;

  @override
  void paint(Canvas canvas, Size size) {
    final p = press.value.clamp(0.0, 1.0);
    if (p == 0) return;
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.ink.withValues(alpha: 0.05 * p));
  }

  @override
  bool shouldRepaint(_RowLightPainter oldDelegate) => oldDelegate.press != press;
}
