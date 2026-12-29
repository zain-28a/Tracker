import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../domain/insights/insights.dart';
import '../../ui/controls/controls.dart';
import '../../ui/sheets/app_sheet.dart';
import '../planning/month_calendar.dart';
import 'logic/insight_text.dart';

/// How the days are chosen.
enum _Reach { week, month, free }

/// Lets the user choose any days up to today: a week, a month, or from one
/// day to another. Answers `null` when the sheet is put away.
Future<DateSpan?> showSpanSheet(
  BuildContext context, {
  required String title,
  required DateSpan value,
}) {
  final choice = ValueNotifier<DateSpan>(value);
  final today = AppScope.of(context).today;
  return showAppSheet<DateSpan>(
    context,
    title: title,
    barrierLabel: context.l10n.actionClose,
    builder: (_) => _SpanBody(choice: choice, today: today),
    footer: (sheet) => ValueListenableBuilder<DateSpan>(
      valueListenable: choice,
      builder: (_, span, _) => PrimaryButton(
        label: context.l10n.actionDone,
        // Days that are all still ahead have nothing to show.
        onPressed: span.first.isAfter(today)
            ? null
            : () => AppSheetController.of(sheet).close(span),
      ),
    ),
  );
}

class _SpanBody extends StatefulWidget {
  const _SpanBody({required this.choice, required this.today});

  final ValueNotifier<DateSpan> choice;
  final LogicalDate today;

  @override
  State<_SpanBody> createState() => _SpanBodyState();
}

class _SpanBodyState extends State<_SpanBody> {
  late _Reach _reach = switch (widget.choice.value) {
    final span when span == DateSpan.weekOf(span.first) => _Reach.week,
    final span when span == DateSpan.monthOf(span.first) => _Reach.month,
    _ => _Reach.free,
  };

  /// Whether the next day chosen is the end of a free span.
  bool _endNext = false;

  DateSpan get _span => widget.choice.value;

  void _setReach(_Reach reach) => setState(() {
    _reach = reach;
    _endNext = false;
    if (reach == _Reach.week) widget.choice.value = DateSpan.weekOf(_span.first);
    if (reach == _Reach.month) widget.choice.value = DateSpan.monthOf(_span.first);
  });

  void _setDay(LogicalDate day) => setState(() {
    switch (_reach) {
      case _Reach.week:
        widget.choice.value = DateSpan.weekOf(day);
      case _Reach.month:
        widget.choice.value = DateSpan.monthOf(day);
      case _Reach.free:
        widget.choice.value = _endNext && !day.isBefore(_span.first)
            ? DateSpan(_span.first, day)
            : DateSpan.day(day);
        _endNext = !_endNext || day.isBefore(_span.first);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SegmentedControl<_Reach>(
          segments: <Segment<_Reach>>[
            Segment<_Reach>(value: _Reach.week, label: l10n.analyticsPeriodWeek),
            Segment<_Reach>(value: _Reach.month, label: l10n.analyticsPeriodMonth),
            Segment<_Reach>(value: _Reach.free, label: l10n.insightsAnyDays),
          ],
          selected: _reach,
          onChanged: _setReach,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(text.span(_span, widget.today), style: AppText.tileTitle, textAlign: TextAlign.center),
        Text(
          _reach != _Reach.free
              ? l10n.insightsDays(_span.length)
              : _endNext
              ? l10n.insightsPickEnd
              : l10n.insightsPickStart,
          style: AppText.meta,
          textAlign: TextAlign.center,
        ),
        MonthCalendar(value: _endNext ? _span.first : _span.last, onChanged: _setDay),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
