import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../ui/controls/controls.dart';
import 'entry_form.dart';
import 'entry_text.dart';

/// Steps to the day before or after, with the chosen day between; tapping
/// the day opens the calendar. The earlier day is at the left in both
/// languages, as on every time axis of the app.
class DayStepper extends StatelessWidget {
  /// Moves the day of [form].
  const DayStepper({super.key, required this.form});

  /// The sheet's state.
  final EntryForm form;

  @override
  Widget build(BuildContext context) {
    final text = EntryText.of(context);
    final label = text.day(form.day, form.today);
    return GeometryLtr(
      child: Row(
        children: <Widget>[
          _StepButton(
            forward: false,
            label: text.l10n.entryPreviousDay,
            onPressed: () => unawaited(form.selectDay(form.day.previous)),
          ),
          Expanded(
            child: Center(
              child: ReadingDirection(
                child: AppChip(
                  label: label,
                  selected: form.isPicking,
                  semanticLabel: '${text.l10n.entryPickDay}, $label',
                  onPressed: form.togglePicking,
                ),
              ),
            ),
          ),
          _StepButton(
            forward: true,
            label: text.l10n.entryNextDay,
            onPressed: form.day.isBefore(form.today)
                ? () => unawaited(form.selectDay(form.day.next))
                : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.forward, required this.label, required this.onPressed});

  final bool forward;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconCircleButton(
    semanticLabel: label,
    onPressed: onPressed,
    // The chevron points along the reading direction: turn that, not the row.
    icon: Directionality(
      textDirection: forward ? TextDirection.ltr : TextDirection.rtl,
      child: const GlyphIcon(Glyph.chevron, size: 15, stroke: 2),
    ),
  );
}

/// A month of days to choose from. Days that hold entries carry a dot in the
/// tracker's colour, skipped days a hollow one, and days to come cannot be
/// chosen.
class DayCalendar extends StatefulWidget {
  /// Chooses the day of [form].
  const DayCalendar({super.key, required this.form});

  /// The sheet's state.
  final EntryForm form;

  @override
  State<DayCalendar> createState() => _DayCalendarState();
}

class _DayCalendarState extends State<DayCalendar> {
  late LogicalDate _month = _firstOf(widget.form.day);
  Map<LogicalDate, bool> _marks = const <LogicalDate, bool>{};

  static LogicalDate _firstOf(LogicalDate day) => LogicalDate(day.year, day.month, 1);

  LogicalDate get _nextMonth => _firstOf(_month.addDays(31));

  @override
  void initState() {
    super.initState();
    unawaited(_loadMarks());
  }

  Future<void> _loadMarks() async {
    final month = _month;
    final marks = await widget.form.marksBetween(month, _nextMonth.previous);
    if (mounted && month == _month) setState(() => _marks = marks);
  }

  void _show(LogicalDate month) {
    setState(() {
      _month = month;
      _marks = const <LogicalDate, bool>{};
    });
    unawaited(_loadMarks());
  }

  @override
  Widget build(BuildContext context) {
    final text = EntryText.of(context);
    final form = widget.form;
    final today = form.today;
    final lead = (_month.weekday - kWeekStart) % 7;
    final count = _nextMonth.differenceInDays(_month);
    final first = _month.addDays(-lead);
    // Always six rows, so that the sheet keeps its height from month to month.
    return GeometryLtr(
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              _StepButton(
                forward: false,
                label: text.l10n.entryPreviousMonth,
                onPressed: () => _show(_firstOf(_month.previous)),
              ),
              Expanded(
                child: ReadingDirection(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      text.month(_month),
                      style: AppText.tileTitle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              _StepButton(
                forward: true,
                label: text.l10n.entryNextMonth,
                onPressed: _nextMonth.isAfter(today) ? null : () => _show(_nextMonth),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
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
                      final slot => _Day(
                        day: first.addDays(slot),
                        form: form,
                        mark: _marks[first.addDays(slot)],
                      ),
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.form, required this.mark});

  final LogicalDate day;
  final EntryForm form;
  final bool? mark;

  static const double height = 42;

  @override
  Widget build(BuildContext context) {
    final text = EntryText.of(context);
    final chosen = day == form.day;
    final ahead = day.isAfter(form.today);
    final full = text.fullDay(day, form.today);
    return Pressable(
      onPressed: ahead ? null : () => unawaited(form.selectDay(day)),
      feedback: FeedbackToken.selection,
      pressedScale: 0.92,
      selected: chosen,
      excludeSemantics: true,
      semanticLabel: switch (mark) {
        true => text.l10n.entryDayLogged(full),
        false => text.l10n.entryDaySkipped(full),
        null => full,
      },
      child: SizedBox(
        height: height,
        child: CustomPaint(
          painter: _DayPainter(
            chosen: chosen,
            today: day == form.today,
            mark: mark,
            color: Color(form.tracker.color),
          ),
          child: Center(
            child: Text(
              '${day.day}',
              style: AppText.figureRow.copyWith(
                height: 1,
                color: chosen
                    ? AppColors.onWhite
                    : ahead
                    ? AppColors.faint
                    : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayPainter extends CustomPainter {
  const _DayPainter({
    required this.chosen,
    required this.today,
    required this.mark,
    required this.color,
  });

  final bool chosen;
  final bool today;
  final bool? mark;
  final Color color;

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
    if (mark == null) return;
    final dot = Paint()..color = chosen ? AppColors.onWhite : color;
    if (!mark!) {
      dot
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
    }
    canvas.drawCircle(disc.center.translate(0, 12), mark! ? 2.2 : 1.8, dot);
  }

  @override
  bool shouldRepaint(_DayPainter oldDelegate) =>
      oldDelegate.chosen != chosen ||
      oldDelegate.today != today ||
      oldDelegate.mark != mark ||
      oldDelegate.color != color;
}
