import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/insights/insights.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import '../analytics/logic/analytics_text.dart';
import 'logic/insight_text.dart';
import 'logic/insights_controller.dart';
import 'records_behind_screen.dart';
import 'span_sheet.dart';
import 'widgets/insight_page.dart';

/// Any two periods beside each other: overall, in tasks, and tracker by
/// tracker. The earlier one stands at the left, as time runs.
class CompareScreen extends StatefulWidget {
  /// Creates the page. It starts with the last whole week and the one before.
  const CompareScreen({super.key, required this.controller});

  /// The insights, owned by the screen below.
  final InsightsController controller;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  late final DateSpan _thisWeek = DateSpan.weekOf(AppScope.of(context).today);
  late DateSpan _to = DateSpan.weekOf(_thisWeek.first.previous);
  late DateSpan _from = DateSpan.weekOf(_to.first.previous);

  Future<void> _choose({required bool from}) async {
    final span = await showSpanSheet(
      context,
      title: from ? context.l10n.insightsFirstPeriod : context.l10n.insightsSecondPeriod,
      value: from ? _from : _to,
    );
    if (span == null || !mounted) return;
    setState(() {
      from ? _from = span : _to = span;
      // Time runs from left to right, whichever was changed.
      if (_to.first.isBefore(_from.first)) {
        final later = _from;
        _from = _to;
        _to = later;
      }
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final data = widget.controller.data;
      final comparison = data == null
          ? null
          : PeriodComparison.of(
              data.histories,
              also: data.screen,
              from: _from,
              to: _to,
              today: data.today,
              tasks: data.tasks,
            );
      return InsightPage(
        title: l10n.insightsCompare,
        main: <Widget>[
          if (data != null) ...<Widget>[
            GeometryLtr(
              child: Row(
                children: <Widget>[
                  Expanded(child: _period(context, data, _from, from: true)),
                  const SizedBox(width: AppSpacing.tileGap),
                  Expanded(child: _period(context, data, _to, from: false)),
                ],
              ),
            ),
            if (comparison != null) ...<Widget>[
              _overall(context, comparison),
              if (!comparison.sameLength) InsightNote(l10n.insightsOtherLength, quiet: true),
            ],
          ],
        ],
        side: <Widget>[
          if (data != null && comparison != null && comparison.trackers.isNotEmpty)
            GroupedList(
              header: l10n.analyticsBreakdownTrackers,
              footer: comparison.trackers.any((change) => change.goalChanged)
                  ? l10n.insightsGoalChanged
                  : null,
              children: <Widget>[
                for (final change in comparison.trackers) _tracker(context, data, change),
              ],
            ),
        ],
      );
    },
  );

  Widget _period(BuildContext context, InsightsData data, DateSpan span, {required bool from}) {
    final l10n = context.l10n;
    final label = from ? l10n.insightsFirstPeriod : l10n.insightsSecondPeriod;
    final dates = InsightText.of(context).span(span, data.today);
    return ReadingDirection(
      child: DepthTile(
        semanticLabel: '$label: $dates',
        onPressed: () => unawaited(_choose(from: from)),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: AppText.meta),
                  const SizedBox(height: 2),
                  Text(dates, style: AppText.rowTitle, maxLines: 2),
                ],
              ),
            ),
            const RotatedBox(
              quarterTurns: 1,
              child: GlyphIcon(Glyph.chevron, size: 13, color: AppColors.faint),
            ),
          ],
        ),
      ),
    );
  }

  Widget _overall(BuildContext context, PeriodComparison comparison) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    final change = comparison.adherence;
    final points = change == null
        ? null
        : (comparison.to.adherence! * 100).round() - (comparison.from.adherence! * 100).round();
    Widget figure(double? value) => value == null
        ? Text('–', style: AppText.figureLarge.copyWith(color: AppColors.muted))
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              RollingNumber(value: (value * 100).round(), style: AppText.figureLarge, rollFrom: 0),
              const SizedBox(width: 3),
              Text(l10n.analyticsPercentSign, style: AppText.caption),
            ],
          );
    Widget line(String label, String from, String to) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: MergeSemantics(
        child: GeometryLtr(
          child: Row(
            children: <Widget>[
              Expanded(child: _end(from, Alignment.centerLeft)),
              Expanded(
                flex: 2,
                child: ReadingDirection(
                  child: Text(label, style: AppText.caption, textAlign: TextAlign.center),
                ),
              ),
              Expanded(child: _end(to, Alignment.centerRight)),
            ],
          ),
        ),
      ),
    );
    final from = comparison.from;
    final to = comparison.to;
    int met(SpanSummary side) => side.trackers.values.fold(0, (sum, t) => sum + t.met);
    int due(SpanSummary side) => side.trackers.values.fold(0, (sum, t) => sum + t.scheduled);
    int entries(SpanSummary side) => side.trackers.values.fold(0, (sum, t) => sum + t.entryCount);
    String of(int part, int whole) => whole == 0 ? '–' : AppFormat.ltr('$part / $whole');
    return DepthTile(
      hero: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.analyticsOverall, style: AppText.caption, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            label: <String>[
              for (final side in <SpanSummary>[from, to])
                if (side.adherence case final value?) text.percent(value),
            ].join(' – '),
            excludeSemantics: true,
            child: GeometryLtr(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Align(alignment: Alignment.centerLeft, child: figure(from.adherence)),
                  ),
                  if (points != null)
                    ReadingDirection(
                      child: AppChip(
                        label: points == 0
                            ? l10n.insightsNoChange
                            : l10n.insightsPoints(
                                points.abs(),
                                AnalyticsText.signed(points, '${points.abs()}'),
                              ),
                      ),
                    ),
                  Expanded(
                    child: Align(alignment: Alignment.centerRight, child: figure(to.adherence)),
                  ),
                ],
              ),
            ),
          ),
          line(l10n.insightsGoalsMet, of(met(from), due(from)), of(met(to), due(to))),
          line(l10n.analyticsEntryCount, '${entries(from)}', '${entries(to)}'),
          if (from.plannedTasks + to.plannedTasks > 0)
            line(
              l10n.insightsTasksOnDay,
              of(from.finishedTasks, from.plannedTasks),
              of(to.finishedTasks, to.plannedTasks),
            ),
        ],
      ),
    );
  }

  static Widget _end(String figure, Alignment alignment) => Align(
    alignment: alignment,
    child: Text(figure, style: AppText.figureRow),
  );

  Widget _tracker(BuildContext context, InsightsData data, TrackerChange change) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    final history = change.history;
    final scored = change.from.adherence != null || change.to.adherence != null;
    String side(TrackerSpan span) => scored
        ? span.adherence == null
              ? '–'
              : text.percent(span.adherence!)
        : span.daily == null
        ? '–'
        : text.typical(history, span.daily!, data.rule);
    final daily = change.from.daily != null && change.to.daily != null && scored
        ? '${l10n.insightsPerDay}: '
              '${text.typical(history, change.from.daily!, data.rule)} ${_arrow(context)} '
              '${text.typical(history, change.to.daily!, data.rule)}'
        : null;
    return GroupedRow(
      leading: ColorDot(color: Color(history.tracker.color)),
      title: change.goalChanged ? '${history.tracker.name} *' : history.tracker.name,
      subtitle: daily,
      value: _change(context, side(change.from), side(change.to)),
      showChevron: true,
      onPressed: () => openRecordsBehind(
        context,
        title: history.tracker.name,
        note:
            '${text.span(_from, data.today)}${l10n.analyticsListSeparator}'
            '${text.span(_to, data.today)}',
        trackerIds: <String>[history.id],
        days: <DateSpan>[_from, _to].expand((span) => span.days),
      ),
    );
  }

  static final RegExp _arabic = RegExp(r'[\u0600-\u06FF]');

  /// Figures stand like the two periods above, the first on the left; amounts
  /// with words in them are read in their own direction.
  static String _change(BuildContext context, String from, String to) =>
      _arabic.hasMatch('$from$to') ? '$from ${_arrow(context)} $to' : AppFormat.ltr('$from → $to');

  /// Points from the first figure to the second, in the order they are read.
  static String _arrow(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? '←' : '→';
}
