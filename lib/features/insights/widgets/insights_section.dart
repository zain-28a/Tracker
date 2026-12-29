import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../app/push_page.dart';
import '../../../core/direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/insights/insights.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../../analytics/logic/analytics_period.dart';
import '../../reports/widgets/reports_tile.dart';
import '../compare_screen.dart';
import '../logic/insight_text.dart';
import '../logic/insights_controller.dart';
import '../records_screen.dart';
import '../relations_screen.dart';
import '../rhythm_screen.dart';
import '../task_insights_screen.dart';
import '../trend_screen.dart';

/// What Analytics shows beyond its one period: the reports, and a tile for
/// each kind of insight that opens its page. Nothing is shown before the
/// first entry.
class InsightsSection extends StatefulWidget {
  /// Creates the section.
  const InsightsSection({super.key});

  @override
  State<InsightsSection> createState() => _InsightsSectionState();
}

class _InsightsSectionState extends State<InsightsSection> {
  late final InsightsController _controller = InsightsController(AppScope.of(context));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(Widget Function(InsightsController controller) page) =>
      pushPage<void>(Navigator.of(context), (_) => page(_controller));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final data = _controller.data;
      if (data == null || (!data.hasEntries && data.recentTasks.isEmpty)) {
        return const SizedBox.shrink();
      }
      final text = InsightText.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.md, AppSpacing.xs, 10),
            child: Semantics(header: true, child: Text(l10n.insightsTitle, style: AppText.heading)),
          ),
          BentoGrid(
            children: <Widget>[
              BentoItem.full(child: ReportsTile(records: data)),
              BentoItem.half(
                child: _Tile(
                  title: l10n.insightsTrend,
                  line: text.direction(data.trend.direction),
                  visual: _Trend(trend: data.trend),
                  onPressed: () => _open((c) => TrendScreen(controller: c)),
                ),
              ),
              BentoItem.half(
                child: _Tile(
                  title: l10n.insightsRhythm,
                  line: _rhythm(text, data),
                  visual: _Bars(
                    values: <double?>[for (final b in data.weekdays.buckets) b.mean],
                    lit: _litWeekday(data.weekdays),
                  ),
                  onPressed: () => _open((c) => RhythmScreen(controller: c)),
                ),
              ),
              BentoItem.half(
                child: _Tile(
                  title: l10n.insightsRecords,
                  line: _record(text, data),
                  onPressed: () => _open((c) => RecordsScreen(controller: c)),
                ),
              ),
              BentoItem.half(
                child: _Tile(
                  title: l10n.insightsRelations,
                  line: data.relations.isEmpty
                      ? l10n.insightsLater
                      : l10n.insightsPair(
                          data.history(data.relations.first.firstId)!.tracker.name,
                          data.history(data.relations.first.secondId)!.tracker.name,
                        ),
                  onPressed: () => _open((c) => RelationsScreen(controller: c)),
                ),
              ),
              BentoItem.full(
                child: _Tile(
                  title: l10n.insightsCompare,
                  line: l10n.insightsCompareLine,
                  onPressed: () => _open((c) => CompareScreen(controller: c)),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );

  static String _rhythm(InsightText text, InsightsData data) {
    final finding = data.weekdays.weakest ?? data.weekdays.strongest;
    if (finding != null) {
      final day = text.weekday(finding.weekday);
      return data.weekdays.weakest != null
          ? text.l10n.insightsHardest(day)
          : text.l10n.insightsStrongest(day);
    }
    if (data.hours.peak case final peak?) return text.hours(peak);
    return data.weekdays.isReady ? text.l10n.insightsEven : text.l10n.insightsLater;
  }

  static int? _litWeekday(WeekdayProfile profile) {
    final finding = profile.weakest ?? profile.strongest;
    if (finding == null) return null;
    return profile.buckets.indexWhere((bucket) => bucket.weekday == finding.weekday);
  }

  static String _record(InsightText text, InsightsData data) {
    for (final record in data.overallRecords) {
      if (record.kind == RecordKind.bestWeek) {
        return '${text.l10n.insightsBestWeek}: ${text.percent(record.value)}';
      }
    }
    final first = data.trackerRecords.entries.firstOrNull;
    return first == null
        ? text.l10n.insightsLater
        : '${first.key.tracker.name}: ${recordName(text.l10n, first.value.first.kind)}';
  }
}

/// The tasks of the period, for the end of the breakdown in Analytics: what
/// was planned and finished on its day (owner decision 24). Nothing when no
/// task was planned.
class TasksAdherenceRow extends StatefulWidget {
  /// Creates the row for [period].
  const TasksAdherenceRow({super.key, required this.period});

  /// The period Analytics shows.
  final AnalyticsPeriod period;

  @override
  State<TasksAdherenceRow> createState() => _TasksAdherenceRowState();
}

class _TasksAdherenceRowState extends State<TasksAdherenceRow> {
  late final InsightsController _controller = InsightsController(AppScope.of(context));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final data = _controller.data;
      final insight = data == null
          ? null
          : TaskInsight.of(
              data.tasks,
              data.sessions,
              DateSpan(widget.period.first, widget.period.last),
              now: data.now,
              rule: data.rule,
            );
      final adherence = insight?.adherence;
      if (insight == null || adherence == null) return const SizedBox.shrink();
      final l10n = context.l10n;
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.tileGap),
        child: GroupedList(
          footer: l10n.insightsTasksApart,
          children: <Widget>[
            GroupedRow(
              leading: const ColorDot(color: AppColors.ink),
              title: l10n.insightsTasks,
              subtitle: l10n.insightsOfPlanned(insight.finishedOnDay, insight.planned),
              value: AppFormat.ltr(l10n.analyticsPercentValue(AppFormat.percent(adherence))),
              progress: RowProgress(value: adherence, color: AppColors.ink),
              showChevron: true,
              onPressed: () => pushPage<void>(
                Navigator.of(context),
                (_) => TaskInsightsScreen(kind: widget.period.kind),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.line, required this.onPressed, this.visual});

  final String title;
  final String line;
  final Widget? visual;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DepthTile(
    semanticLabel: '$title. $line',
    onPressed: onPressed,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(title, style: AppText.tileTitle)),
            Transform.flip(
              flipX: Directionality.of(context) == TextDirection.rtl,
              child: const GlyphIcon(Glyph.chevron, size: 12, color: AppColors.faint, stroke: 1.8),
            ),
          ],
        ),
        if (visual != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          SizedBox(height: 36, child: visual),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(line, style: AppText.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
      ],
    ),
  );
}

class _Trend extends StatelessWidget {
  const _Trend({required this.trend});

  final Trend trend;

  @override
  Widget build(BuildContext context) => trend.known < 2
      ? const SizedBox.shrink()
      : LayoutBuilder(
          builder: (context, constraints) => Sparkline(
            values: <double?>[for (final week in trend.weeks) week.value],
            semanticLabel: '',
            size: Size(constraints.maxWidth, 36),
          ),
        );
}

/// Seven small bars from Sunday to Saturday, the one that stands out lit.
class _Bars extends StatelessWidget {
  const _Bars({required this.values, required this.lit});

  final List<double?> values;
  final int? lit;

  @override
  Widget build(BuildContext context) => GeometryLtr(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        for (final (i, value) in values.indexed) ...<Widget>[
          if (i > 0) const SizedBox(width: 5),
          Expanded(
            child: FractionallySizedBox(
              heightFactor: ((value ?? 0) * 0.92 + 0.08).clamp(0.08, 1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: value == null
                      ? AppColors.hairline
                      : lit == null || lit == i
                      ? AppColors.ink
                      : AppColors.faint,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
