import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../ui/controls/controls.dart';
import 'planning_text.dart';

/// A month of days to choose from, with a step to the months around it.
///
/// It runs left to right in both languages and keeps its height from month to
/// month. Today carries a ring.
class MonthCalendar extends StatefulWidget {
  /// Creates the calendar.
  const MonthCalendar({super.key, required this.value, required this.onChanged, this.first});

  /// The chosen day, or `null` for none.
  final LogicalDate? value;

  /// Called with the tapped day.
  final ValueChanged<LogicalDate> onChanged;

  /// The earliest day that can be chosen, or `null` for any.
  final LogicalDate? first;

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  LogicalDate? _month;

  static LogicalDate _firstOf(LogicalDate day) => LogicalDate(day.year, day.month, 1);

  @override
  void didUpdateWidget(MonthCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A day chosen elsewhere ("Next week") brings its month with it.
    final value = widget.value;
    if (value != null && value != oldWidget.value) _month = _firstOf(value);
  }

  @override
  Widget build(BuildContext context) {
    final text = PlanningText.of(context);
    final l10n = context.l10n;
    final month = _month ??= _firstOf(widget.value ?? text.today);
    final next = _firstOf(month.addDays(31));
    final lead = (month.weekday - kWeekStart) % 7;
    final count = next.differenceInDays(month);
    final first = month.addDays(-lead);
    final earliest = widget.first;
    return GeometryLtr(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              _MonthStep(
                forward: false,
                label: l10n.entryPreviousMonth,
                onPressed: earliest != null && !month.isAfter(earliest)
                    ? null
                    : () => setState(() => _month = _firstOf(month.previous)),
              ),
              Expanded(
                child: ReadingDirection(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      text.month(month),
                      style: AppText.tileTitle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              _MonthStep(
                forward: true,
                label: l10n.entryNextMonth,
                onPressed: () => setState(() => _month = next),
              ),
            ],
          ),
          ExcludeSemantics(
            child: Row(
              children: <Widget>[
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      text.weekdayLetter((kWeekStart - 1 + i) % 7 + 1),
                      style: AppText.meta,
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
          for (var week = 0; week < 6; week++)
            Row(
              children: <Widget>[
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: switch (week * 7 + i) {
                      final slot when slot < lead || slot >= lead + count => const SizedBox(
                        height: _Day.height,
                      ),
                      final slot => _day(text, first.addDays(slot)),
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _day(PlanningText text, LogicalDate day) => _Day(
    key: ValueKey<LogicalDate>(day),
    number: day.day,
    label: text.fullDay(day),
    chosen: day == widget.value,
    today: day == text.today,
    onPressed: (widget.first?.isAfter(day) ?? false) ? null : () => widget.onChanged(day),
  );
}

class _MonthStep extends StatelessWidget {
  const _MonthStep({required this.forward, required this.label, required this.onPressed});

  final bool forward;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconCircleButton(
    semanticLabel: label,
    onPressed: onPressed,
    icon: Directionality(
      textDirection: forward ? TextDirection.ltr : TextDirection.rtl,
      child: const GlyphIcon(Glyph.chevron, size: 15, stroke: 2),
    ),
  );
}

class _Day extends StatelessWidget {
  const _Day({
    super.key,
    required this.number,
    required this.label,
    required this.chosen,
    required this.today,
    required this.onPressed,
  });

  final int number;
  final String label;
  final bool chosen;
  final bool today;
  final VoidCallback? onPressed;

  static const double height = 40;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    pressedScale: 0.92,
    selected: chosen,
    excludeSemantics: true,
    semanticLabel: label,
    child: SizedBox(
      height: height,
      child: CustomPaint(
        painter: _DayPainter(chosen: chosen, today: today),
        child: Center(
          child: Text(
            '$number',
            style: AppText.figureRow.copyWith(
              height: 1,
              color: chosen
                  ? AppColors.onWhite
                  : onPressed == null
                  ? AppColors.faint
                  : AppColors.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

class _DayPainter extends CustomPainter {
  const _DayPainter({required this.chosen, required this.today});

  final bool chosen;
  final bool today;

  @override
  void paint(Canvas canvas, Size size) {
    final disc = Rect.fromCircle(center: size.center(Offset.zero), radius: 18);
    if (chosen) {
      drawRaised(
        canvas,
        disc,
        AppRadii.pill,
        const RaisedStyle(face: AppColors.whiteButton, rim: AppColors.ink, shadowOffset: 2),
      );
    } else if (today) {
      canvas.drawCircle(
        disc.center,
        17.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = AppColors.ink.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(_DayPainter oldDelegate) =>
      oldDelegate.chosen != chosen || oldDelegate.today != today;
}
