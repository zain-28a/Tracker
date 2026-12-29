import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../logic/analytics_period.dart';
import '../logic/analytics_report.dart';
import '../logic/analytics_text.dart';
import 'day_curve_chart.dart';
import 'figure.dart';

/// Overall adherence: the figure, the difference from the period before and
/// the line of the days. Moving a finger along the line turns the figure into
/// that day's.
class AdherenceHero extends StatefulWidget {
  /// Creates the tile.
  const AdherenceHero({super.key, required this.report});

  /// What to show.
  final AnalyticsReport report;

  @override
  State<AdherenceHero> createState() => _AdherenceHeroState();
}

class _AdherenceHeroState extends State<AdherenceHero> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final report = widget.report;
    final overall = report.adherence;
    final isDay = report.period.kind == PeriodKind.day;
    final curve = report.dayCurve;
    if (overall == null && (isDay || report.series.every((p) => p.value == null))) {
      return DepthTile(
        hero: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.analyticsOverall, style: AppText.caption),
            const SizedBox(height: AppSpacing.sm),
            Text(
              report.hasGoals ? l10n.analyticsNothingScheduled : l10n.analyticsNoGoals,
              style: AppText.body,
            ),
          ],
        ),
      );
    }

    final text = AnalyticsText.of(context);
    final selected = _selected;
    final point = isDay || selected == null || selected >= report.series.length
        ? null
        : report.series[selected];
    final moment = curve == null || selected == null || selected >= curve.length
        ? null
        : curve[selected];
    final shown = moment?.value ?? point?.value ?? overall;
    final inspecting = point != null || moment != null;
    final range = text.range(report.series.first.first, report.series.last.last);
    final percent = shown == null ? null : AppFormat.percent(shown);
    // Nothing scheduled is not the same as zero.
    final chartLabel = overall == null
        ? l10n.analyticsNothingScheduled
        : l10n.analyticsOverallChart(range, AppFormat.percent(overall));
    // One mark is not a line. A week with few of them shows its days as rings,
    // as Today does; a month or a year is told by the figure until it has two.
    final known = report.series.where((p) => p.value != null).length;
    final isWeek = report.series.length == DateTime.daysPerWeek;
    final hasLine = known >= (isWeek ? WeekRings.daysForLine : 2);
    return DepthTile(
      hero: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            moment != null
                ? text.clock(moment.at.hour * 60 + moment.at.minute)
                : point == null
                ? l10n.analyticsOverall
                : text.range(point.first, point.last, today: report.today),
            style: AppText.caption,
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 64,
            child: percent == null
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(l10n.analyticsNothingScheduled, style: AppText.body),
                  )
                : Row(
                    children: <Widget>[
                      Flexible(
                        flex: 0,
                        child: Figure(
                          parts: <FigurePart>[
                            FigurePart((shown! * 100).round(), unit: l10n.analyticsPercentSign),
                          ],
                          semanticLabel: l10n.analyticsPercentValue(percent),
                          style: AppText.figureHero,
                          unitStyle: AppText.figureHeroUnit,
                          scrubbing: inspecting,
                          rollIn: true,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: ChangeChip(
                            label: _changeLabel(report, l10n),
                            visible: !inspecting,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (curve != null)
            DayCurveChart(
              curve: curve,
              report: report,
              text: text,
              onSelected: (index) => setState(() => _selected = index),
            )
          else if (hasLine)
            AreaLineChart(
              height: 84,
              showAxis: false,
              showBubble: false,
              maxY: 100,
              // Days without a schedule are not gaps in the user's effort.
              bridgeGaps: true,
              points: <ChartPoint>[
                for (final p in report.series)
                  ChartPoint(
                    value: p.value == null ? null : p.value! * 100,
                    label: text.dayWithYear(p.first),
                    valueLabel: p.value == null
                        ? ''
                        : l10n.analyticsPercentValue(AppFormat.percent(p.value!)),
                  ),
              ],
              semanticLabel: chartLabel,
              onSelected: (index) => setState(() => _selected = index),
            ),
          if (isDay)
            const SizedBox.shrink()
          else if (hasLine)
            _Ends(report: report, text: text)
          else if (isWeek)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: WeekRings(
                semanticLabel: chartLabel,
                days: <RingDay>[
                  for (final p in report.series)
                    RingDay(
                      label: text.weekdayLetter(p.first),
                      value: p.value,
                      isCurrent: p.first == report.today,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String? _changeLabel(AnalyticsReport report, AppLocalizations l10n) {
    final change = report.change;
    if (change == null) return null;
    final period = report.period.kind.name;
    return change == 0
        ? l10n.analyticsNoChange(period)
        : l10n.analyticsChange(period, AnalyticsText.signed(change, '${change.abs()}'));
  }
}

/// Names the first and the last mark of the line, which has no axis.
class _Ends extends StatelessWidget {
  const _Ends({required this.report, required this.text});

  final AnalyticsReport report;
  final AnalyticsText text;

  @override
  Widget build(BuildContext context) {
    String name(AdherencePoint point) => switch (report.period.kind) {
      PeriodKind.day || PeriodKind.week => text.weekday(point.first),
      PeriodKind.month => '${point.first.day}',
      PeriodKind.year => text.month(point.last),
    };
    Widget label(AdherencePoint point) =>
        ReadingDirection(child: Text(name(point), style: AppText.figureSmall));
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: GeometryLtr(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[label(report.series.first), label(report.series.last)],
          ),
        ),
      ),
    );
  }
}

/// The difference from the period before, on a small raised chip. It steps
/// back while a single day is being looked at.
class ChangeChip extends StatelessWidget {
  /// Creates the chip; without a [label] there is none.
  const ChangeChip({super.key, required this.label, this.visible = true});

  /// The difference in words.
  final String? label;

  /// Whether the chip shows; it keeps its place either way.
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    if (label == null) return const SizedBox.shrink();
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: MotionPolicy.of(context).duration(AppDurations.fast),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: AppColors.ink),
        child: AppChip(label: label),
      ),
    );
  }
}
