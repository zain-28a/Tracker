import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../domain/insights/insights.dart';
import '../../domain/tasks/tasks.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import '../analytics/logic/analytics_period.dart';
import '../analytics/logic/period_controller.dart';
import '../analytics/widgets/figure.dart';
import '../analytics/widgets/period_bar.dart';
import '../planning/planning_text.dart';
import 'logic/insight_text.dart';
import 'records_behind_screen.dart';
import 'widgets/insight_page.dart';

/// The tasks of a period, following the records.
class TaskInsightsController extends PeriodController {
  /// Starts at the period of [kind] that holds [date].
  TaskInsightsController(super.services, {super.kind}) {
    final tasks = services.repositories.tasks;
    _subscriptions = <StreamSubscription<void>>[
      tasks.tasks.watchAll().listen((all) {
        _tasks = all;
        _rebuild();
      }),
      tasks.sessions.watchAll().listen((all) {
        _sessions = all;
        _rebuild();
      }),
    ];
  }

  late final List<StreamSubscription<void>> _subscriptions;
  List<Task>? _tasks;
  List<TaskSession>? _sessions;

  /// What the period holds, or `null` while it is being read.
  TaskInsight? get insight => _insight;
  TaskInsight? _insight;

  @override
  LogicalDate? get earliest {
    LogicalDate? first;
    for (final task in _tasks ?? const <Task>[]) {
      for (final day in <LogicalDate?>[
        task.completion?.day,
        task.deadline?.date,
        ...TaskAdherence.plannedDays(task),
      ]) {
        if (day != null && (first == null || day.isBefore(first))) first = day;
      }
    }
    return first;
  }

  @override
  void onPeriodChanged() => _compute();

  void _compute() {
    final tasks = _tasks;
    final sessions = _sessions;
    if (tasks == null || sessions == null) return;
    _insight = TaskInsight.of(
      tasks,
      sessions,
      DateSpan(period.first, period.last),
      now: services.clock.now(),
      rule: services.logicalDay,
    );
  }

  void _rebuild() {
    _compute();
    if (_insight != null) notifyListeners();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}

/// The task plan against what happened: finished on the day, deadlines, and
/// estimates against the time it took.
class TaskInsightsScreen extends StatefulWidget {
  /// Creates the page, starting with the [kind] that holds today.
  const TaskInsightsScreen({super.key, this.kind = PeriodKind.week});

  /// The length of the first period shown.
  final PeriodKind kind;

  @override
  State<TaskInsightsScreen> createState() => _TaskInsightsScreenState();
}

class _TaskInsightsScreenState extends State<TaskInsightsScreen> {
  late final TaskInsightsController _controller = TaskInsightsController(
    AppScope.of(context),
    kind: widget.kind,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final insight = _controller.insight;
      return InsightPage(
        title: l10n.insightsTasks,
        main: <Widget>[
          PeriodBar(controller: _controller),
          if (insight != null) ...<Widget>[
            _plan(context, insight),
            if (insight.deadlines > 0 || insight.accuracy != null) _figures(context, insight),
            if (insight.accuracy case final accuracy?)
              InsightNote(_accuracy(context, accuracy.ratio)),
          ],
        ],
        side: <Widget>[
          if (insight != null) ...<Widget>[
            if (insight.estimated.isNotEmpty) _estimates(context, insight),
            if (insight.deadlinesMissed.isNotEmpty)
              BehindTasks(header: l10n.insightsDeadlinesMissed, tasks: insight.deadlinesMissed),
            if (insight.slipped.isNotEmpty)
              BehindTasks(header: l10n.insightsSlipped, tasks: insight.slipped),
            if (insight.finished.isNotEmpty)
              GroupedList(
                children: <Widget>[
                  GroupedRow(
                    title: l10n.insightsFinished,
                    value: '${insight.finished.length}',
                    showChevron: true,
                    onPressed: () => openRecordsBehind(
                      context,
                      title: l10n.insightsFinished,
                      taskIds: insight.finished.map((task) => task.id),
                    ),
                  ),
                ],
              ),
          ],
        ],
      );
    },
  );

  Widget _plan(BuildContext context, TaskInsight insight) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    final adherence = insight.adherence;
    // The time of a long period is told by its weeks.
    final buckets = bucketByDate(
      <LogicalDate, double>{for (final day in insight.days) day.day: ?day.value},
      first: insight.span.first,
      last: insight.span.last,
      size: insight.span.length > 31 ? BucketSize.week : BucketSize.day,
    );
    final known = buckets.where((bucket) => bucket.mean != null).length;
    return InsightTile(
      hero: true,
      title: l10n.insightsOnTheDay,
      child: adherence == null
          ? InsightNote(l10n.insightsNoPlan)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Figure(
                      parts: <FigurePart>[
                        FigurePart((adherence * 100).round(), unit: l10n.analyticsPercentSign),
                      ],
                      semanticLabel: text.percent(adherence),
                      style: AppText.figureHero,
                      unitStyle: AppText.figureHeroUnit,
                      rollIn: true,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.insightsOfPlanned(insight.finishedOnDay, insight.planned),
                        style: AppText.caption,
                      ),
                    ),
                  ],
                ),
                if (known > 1) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  AreaLineChart(
                    height: 96,
                    showAxis: false,
                    maxY: 100,
                    bridgeGaps: true,
                    points: <ChartPoint>[
                      for (final bucket in buckets)
                        ChartPoint(
                          value: bucket.mean == null ? null : bucket.mean! * 100,
                          label: text.dates.range(bucket.first, bucket.last),
                          valueLabel: bucket.mean == null ? '' : text.percent(bucket.mean!),
                        ),
                    ],
                    semanticLabel: l10n.insightsOfPlanned(insight.finishedOnDay, insight.planned),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _figures(BuildContext context, TaskInsight insight) {
    final l10n = context.l10n;
    final accuracy = insight.accuracy;
    return BentoGrid(
      children: <Widget>[
        if (insight.deadlines > 0)
          BentoItem.half(
            child: FigureTile(
              caption: l10n.insightsDeadlinesKept,
              figure: Figure(
                parts: <FigurePart>[
                  FigurePart(
                    insight.deadlinesKept.length,
                    unit: l10n.insightsOfCount(insight.deadlines),
                  ),
                ],
                semanticLabel: l10n.insightsOfPlanned(
                  insight.deadlinesKept.length,
                  insight.deadlines,
                ),
              ),
            ),
          ),
        if (accuracy != null)
          BentoItem.half(
            child: FigureTile(
              caption: l10n.insightsTimesEstimate,
              figure: Figure(
                parts: <FigurePart>[
                  FigurePart(
                    accuracy.ratio,
                    unit: '×',
                    format: (v) => AppFormat.number(v, maxDecimals: 1),
                  ),
                ],
                semanticLabel: _accuracy(context, accuracy.ratio),
              ),
            ),
          ),
      ],
    );
  }

  static String _accuracy(BuildContext context, double ratio) {
    final off = ((ratio - 1).abs() * 100).round();
    final l10n = context.l10n;
    if (off < 10) return l10n.insightsEstimatesFit;
    return ratio > 1 ? l10n.insightsEstimatesShort('$off') : l10n.insightsEstimatesLong('$off');
  }

  Widget _estimates(BuildContext context, TaskInsight insight) {
    final text = PlanningText.of(context);
    final byId = <String, EstimatedTask>{for (final e in insight.estimated) e.task.id: e};
    return BehindTasks(
      header: context.l10n.insightsEstimated,
      tasks: <Task>[for (final e in insight.estimated) e.task],
      valueOf: (task) {
        final own = byId[task.id]!;
        return context.l10n.insightsActualOf(
          text.duration(own.actual),
          text.duration(own.estimate),
        );
      },
    );
  }
}
