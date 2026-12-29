import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/models.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../logic/analytics_period.dart';
import '../logic/analytics_text.dart';
import '../logic/tracker_report.dart';
import 'adherence_hero.dart' show ChangeChip;
import 'chart_pick.dart';
import 'figure.dart';

/// A tracker's figure for the period and its chart. Looking along the chart
/// turns the figure into that mark's; choosing a mark shows its entries.
class TrackerHero extends StatefulWidget {
  /// Creates the tile.
  const TrackerHero({super.key, required this.report, required this.onPick});

  /// What to show.
  final TrackerReport report;

  /// Called with the chosen mark, or `null` to let go of it.
  final ValueChanged<TrackerBucket?> onPick;

  @override
  State<TrackerHero> createState() => _TrackerHeroState();
}

class _TrackerHeroState extends State<TrackerHero> {
  int? _selected;

  TrackerReport get _report => widget.report;

  @override
  Widget build(BuildContext context) {
    final text = AnalyticsText.of(context);
    final report = _report;
    final l10n = context.l10n;
    final selected = _selected;
    final bucket = selected == null || selected >= report.buckets.length
        ? null
        : report.buckets[selected];
    // A mark without entries counts as zero where days add up.
    final value = bucket == null
        ? report.value
        : bucket.value ?? (report.measure.accumulates ? 0.0 : report.value);
    return DepthTile(
      hero: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ColorDot(color: Color(report.tracker.color), size: 8),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  bucket == null
                      ? caption(report, l10n)
                      : text.span(bucket.first, bucket.last, report.today),
                  style: AppText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 40,
            child: value == null
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(l10n.analyticsNothingLogged, style: AppText.body),
                  )
                : Row(
                    children: <Widget>[
                      Flexible(flex: 0, child: _figure(text, value, scrubbing: bucket != null)),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: ChangeChip(label: _change(text), visible: bucket == null),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ChartPick<int>(
            onLook: (index) => setState(() => _selected = index),
            onPick: (index) => widget.onPick(
              index == null || index >= report.buckets.length ? null : report.buckets[index],
            ),
            builder: (context, onSelected) => _chart(text, onSelected),
          ),
        ],
      ),
    );
  }

  /// What the figure of [report] is.
  static String caption(TrackerReport report, AppLocalizations l10n) => switch (report.measure) {
    TrackerMeasure.total =>
      report.tracker.primaryField!.type.isTimed ? l10n.analyticsTotalTime : l10n.analyticsTotal,
    TrackerMeasure.mean => l10n.analyticsAverage,
    TrackerMeasure.clock => l10n.analyticsAverageTime,
    TrackerMeasure.done => l10n.analyticsDaysDone,
    TrackerMeasure.entries => l10n.analyticsEntryCount,
  };

  Widget _figure(AnalyticsText text, double value, {required bool scrubbing}) {
    final style = AppText.figureLarge;
    final unitStyle = AppText.tileTitle;
    final field = _report.tracker.primaryField;
    final l10n = text.l10n;
    if (_report.measure == TrackerMeasure.clock) {
      return Figure.clock(
        text,
        value + _report.dayStartHour * 60,
        style: style,
        unitStyle: unitStyle,
        scrubbing: scrubbing,
      );
    }
    if (_report.measure == TrackerMeasure.total && field!.type.isTimed) {
      return Figure.duration(
        text,
        value,
        style: style,
        unitStyle: unitStyle,
        scrubbing: scrubbing,
        rollIn: true,
      );
    }
    return Figure(
      semanticLabel: text.measure(_report, value),
      style: style,
      unitStyle: unitStyle,
      scrubbing: scrubbing,
      rollIn: true,
      parts: <FigurePart>[
        FigurePart(
          value,
          format: _report.measure == TrackerMeasure.mean ? _oneDecimal : AppFormat.number,
          unit: switch (_report.measure) {
            TrackerMeasure.done => l10n.analyticsDayUnit(value.round()),
            TrackerMeasure.entries => '',
            _ when field?.type == FieldType.rating => AppFormat.ltr(
              l10n.analyticsOutOf(field!.ratingMax),
            ),
            _ => field?.unit ?? '',
          },
        ),
      ],
    );
  }

  static String _oneDecimal(num value) => AppFormat.number(value, maxDecimals: 1);

  String? _change(AnalyticsText text) {
    final change = _report.change;
    if (change == null) return null;
    final l10n = text.l10n;
    final period = _report.period.kind.name;
    final timed = _report.tracker.primaryField?.type.isTimed ?? false;
    final size = change.abs();
    // Too small to show is no difference.
    final least = timed ? 60 : (_report.measure == TrackerMeasure.mean ? 0.05 : 0.01);
    if (size < least) return l10n.analyticsNoChange(period);
    final magnitude = _report.measure == TrackerMeasure.mean
        ? _oneDecimal(size)
        : text.measure(_report, size);
    return l10n.analyticsChange(period, AnalyticsText.signed(change, magnitude));
  }

  Widget _chart(AnalyticsText text, ValueChanged<int?> onSelected) {
    final report = _report;
    final field = report.tracker.primaryField;
    final timed = report.measure == TrackerMeasure.total && (field?.type.isTimed ?? false);
    // Time reads best in hours, short times in minutes.
    final longest = report.buckets.fold(
      report.chartGoal ?? 0.0,
      (most, b) => (b.value ?? 0) > most ? b.value! : most,
    );
    final inHours = longest >= 2 * 3600;
    final clock = report.measure == TrackerMeasure.clock;
    // Clock times are drawn in hours too, so that ticks fall on round times.
    final scale = clock ? 60.0 : (!timed ? 1.0 : (inHours ? 3600.0 : 60.0));
    final points = <ChartPoint>[
      for (final bucket in report.buckets)
        ChartPoint(
          value: bucket.value == null ? null : bucket.value! / scale,
          label: bucket.first == bucket.last
              ? text.dayWithYear(bucket.first)
              : '${text.dayWithYear(bucket.first)} – ${text.dayWithYear(bucket.last)}',
          valueLabel: bucket.value == null ? '' : text.measure(report, bucket.value!),
          axisLabel: _axisLabel(text, bucket),
        ),
    ];
    final value = report.value;
    final label = text.l10n.analyticsTrackerChart(
      AnalyticsText.isolate(report.tracker.name),
      text.dates(report.period, report.today),
      value == null ? text.l10n.analyticsNothingLogged : text.measure(report, value),
    );
    final color = Color(report.tracker.color);
    final goal = report.chartGoal == null ? null : report.chartGoal! / scale;
    if (report.measure.accumulates) {
      return BarChart(
        height: _height,
        points: points,
        semanticLabel: label,
        color: color,
        showBubble: false,
        goal: goal,
        maxY: report.measure == TrackerMeasure.done && report.bucketSize == BucketSize.day
            ? 1
            : null,
        minTickStep: timed ? null : 1,
        formatAxis: timed
            ? (v) =>
                  '${AppFormat.number(v)} '
                  '${inHours ? text.l10n.unitHourShort : text.l10n.unitMinuteShort}'
            : AppFormat.number,
        onSelected: onSelected,
      );
    }
    return AreaLineChart(
      height: _height,
      points: points,
      semanticLabel: label,
      color: color,
      showBubble: false,
      bridgeGaps: true,
      zeroBased: field?.type == FieldType.rating,
      maxY: field?.type == FieldType.rating ? field!.ratingMax.toDouble() : null,
      minTickStep: clock ? 0.5 : (field?.type == FieldType.rating ? 1 : null),
      goal: goal,
      formatAxis: clock ? (v) => text.clock((v + report.dayStartHour) * 60) : AppFormat.number,
      onSelected: onSelected,
    );
  }

  static const double _height = 172;

  String _axisLabel(AnalyticsText text, TrackerBucket bucket) {
    final first = bucket.first;
    return switch (_report.period.kind) {
      PeriodKind.day || PeriodKind.week => text.weekday(first),
      PeriodKind.month when _report.bucketSize == BucketSize.week => '${first.day}',
      PeriodKind.month => (first.day - 1) % 7 == 0 ? '${first.day}' : '',
      PeriodKind.year when _report.bucketSize == BucketSize.month => text.month(first),
      // Weeks are named by the month that begins in them.
      PeriodKind.year => bucket.last.day <= 7 || first.day == 1 ? text.month(bucket.last) : '',
    };
  }
}
