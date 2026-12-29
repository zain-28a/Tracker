import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/logical_day.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../logic/analytics_text.dart';
import '../logic/time_stats.dart';
import '../logic/tracker_report.dart';
import 'chart_pick.dart';
import 'figure.dart';

/// The small figures that suit a tracker, two to a row: the 30-day rate
/// before the streak, then averages and how steady the times are.
class TrackerFigures extends StatelessWidget {
  /// Creates the tiles for [report].
  const TrackerFigures({super.key, required this.report});

  /// What to show.
  final TrackerReport report;

  /// Whether there is any tile to show.
  static bool hasAny(TrackerReport report, AnalyticsText text) => _tiles(report, text).isNotEmpty;

  /// Times need a few days before their spread means anything.
  static const int _minTimes = 3;

  static List<Widget> _tiles(TrackerReport report, AnalyticsText text) {
    final l10n = text.l10n;
    Widget days(int count, String unit) => Figure(
      parts: <FigurePart>[FigurePart(count, unit: unit)],
      semanticLabel: '$count $unit',
    );
    final rate = report.rate;
    final streak = report.streak;
    // A streak that ended is not brought up: the longest one is.
    final running = (streak?.current ?? 0) > 0;
    return <Widget>[
      if (rate != null && rate.scheduled > 0)
        FigureTile(
          caption: l10n.analyticsRateCaption,
          figure: days(rate.met, l10n.analyticsRateOf(rate.scheduled)),
        ),
      if (streak != null && streak.longest > 0)
        FigureTile(
          caption: running ? l10n.analyticsCurrentStreak : l10n.analyticsLongestStreak,
          figure: days(
            running ? streak.current : streak.longest,
            l10n.analyticsDayUnit(running ? streak.current : streak.longest),
          ),
        ),
      if (report.dailyAverage case final average? when report.loggedDays > 1)
        FigureTile(
          caption: l10n.analyticsDailyAverage,
          figure: report.tracker.primaryField!.type.isTimed
              ? Figure.duration(text, average)
              : Figure(
                  parts: <FigurePart>[
                    FigurePart(
                      average,
                      unit: report.tracker.primaryField!.unit ?? '',
                      format: (v) => AppFormat.number(v, maxDecimals: 1),
                    ),
                  ],
                  semanticLabel: text.amount(average, report.tracker.primaryField!.unit),
                ),
        ),
      if (report.starts case final starts?)
        FigureTile(caption: l10n.analyticsAverageStart, figure: Figure.clock(text, starts.mean)),
      if (report.ends case final ends?)
        FigureTile(caption: l10n.analyticsAverageEnd, figure: Figure.clock(text, ends.mean)),
      if (report.starts case final starts? when starts.count >= _minTimes)
        _spread(l10n.analyticsStartSpread, starts, text),
      if (report.ends case final ends? when ends.count >= _minTimes)
        _spread(l10n.analyticsEndSpread, ends, text),
      if (report.clock case final clock? when clock.count >= _minTimes)
        _spread(l10n.analyticsTimeSpread, clock, text),
    ];
  }

  static Widget _spread(String caption, ClockStats stats, AnalyticsText text) => FigureTile(
    caption: caption,
    figure: Figure.duration(text, (stats.spread < 1 ? 0 : stats.spread) * 60),
  );

  @override
  Widget build(BuildContext context) => BentoGrid(
    children: <Widget>[
      for (final tile in _tiles(report, AnalyticsText.of(context))) BentoItem.half(child: tile),
    ],
  );
}

/// The calendar year as a heatmap. Choosing a day shows its entries.
class YearTile extends StatelessWidget {
  /// Creates the tile.
  const YearTile({super.key, required this.report, required this.onPick});

  /// What to show.
  final TrackerReport report;

  /// Called with the chosen day, or `null` to let go of it.
  final ValueChanged<LogicalDate?> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = AnalyticsText.of(context);
    final color = Color(report.tracker.color);
    final year = report.year;
    return DepthTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(l10n.analyticsHeatmap('${year.first.year}'), style: AppText.tileTitle),
              ),
              _Legend(color: color),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ChartPick<LogicalDate>(
            onPick: onPick,
            builder: (context, onSelected) => CalendarHeatmap(
              first: year.first,
              last: year.last,
              days: report.heatmap,
              today: report.today,
              color: color,
              semanticLabel: l10n.analyticsHeatmapLabel(
                '${year.first.year}',
                report.heatmap.length,
              ),
              dayLabel: (date) => text.day(date),
              valueLabel: (date) => switch (report.values[date]) {
                null => '',
                final value when report.measure == TrackerMeasure.done =>
                  value > 0 ? l10n.analyticsDone : l10n.analyticsNotDone,
                final value => text.measure(report, value),
              },
              monthLabel: text.month,
              onSelected: onSelected,
            ),
          ),
        ],
      ),
    );
  }
}

/// From less to more, in the tracker's colour. Runs left to right.
class _Legend extends StatelessWidget {
  const _Legend({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GeometryLtr(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(context.l10n.analyticsLess, style: AppText.meta),
          const SizedBox(width: 5),
          for (var level = 0; level <= CalendarHeatmap.levels; level++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: SizedBox.square(
                dimension: 9,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: CalendarHeatmap.colorOf(level, color),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
            ),
          const SizedBox(width: 5),
          Text(context.l10n.analyticsMore, style: AppText.meta),
        ],
      ),
    ),
  );
}

/// How often each option of a selection was chosen.
class OptionList extends StatelessWidget {
  /// Creates the list.
  const OptionList({super.key, required this.options, required this.color});

  /// The options, most frequent first.
  final List<OptionCount> options;

  /// The tracker's colour.
  final Color color;

  @override
  Widget build(BuildContext context) => GroupedList(
    header: context.l10n.analyticsOptions,
    children: <Widget>[
      for (final entry in options)
        GroupedRow(
          key: ValueKey<String>(entry.option.id),
          title: entry.option.label,
          value: context.l10n.analyticsTimes(entry.count),
          progress: RowProgress(value: entry.share, color: color),
        ),
    ],
  );
}
