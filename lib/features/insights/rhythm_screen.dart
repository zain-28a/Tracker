import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/time/logical_day.dart';
import '../../domain/insights/insights.dart';
import '../../domain/scoring/scoring.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import '../analytics/widgets/chart_pick.dart';
import 'logic/insight_text.dart';
import 'logic/insights_controller.dart';
import 'records_behind_screen.dart';
import 'widgets/insight_page.dart';

/// How the days of the week and the hours of the day compare, for everything
/// or for one tracker. A bar opens the days behind it.
class RhythmScreen extends StatefulWidget {
  /// Creates the page.
  const RhythmScreen({super.key, required this.controller});

  /// The insights, owned by the screen below.
  final InsightsController controller;

  @override
  State<RhythmScreen> createState() => _RhythmScreenState();
}

class _RhythmScreenState extends State<RhythmScreen> {
  /// The tracker looked at, or `null` for all of them.
  String? _tracker;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final data = widget.controller.data;
      final chosen = data?.history(_tracker);
      return InsightPage(
        title: l10n.insightsRhythm,
        main: <Widget>[
          if (data != null) ...<Widget>[
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                AppChip(
                  label: l10n.insightsEverything,
                  selected: chosen == null,
                  onPressed: () => setState(() => _tracker = null),
                ),
                for (final history in data.histories)
                  if (history.measure != MeasureKind.none && !history.tracker.isArchived)
                    AppChip(
                      label: history.tracker.name,
                      color: Color(history.tracker.color),
                      selected: chosen == history,
                      onPressed: () => setState(() => _tracker = history.id),
                    ),
              ],
            ),
            _Weekdays(key: ValueKey<String>('w$_tracker'), data: data, history: chosen),
          ],
        ],
        side: <Widget>[
          if (data != null)
            _Hours(key: ValueKey<String>('h$_tracker'), data: data, history: chosen),
        ],
      );
    },
  );
}

class _Weekdays extends StatelessWidget {
  const _Weekdays({super.key, required this.data, required this.history});

  final InsightsData data;
  final TrackerHistory? history;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    final history = this.history;
    final scored =
        history == null ||
        history.scorer
            .between(data.weekdayWindow.first, data.weekdayWindow.last)
            .any((day) => day.isScheduled);
    final profile = history == null
        ? data.weekdays
        : scored
        ? WeekdayProfile.ofAdherence(<TrackerScorer>[history.scorer], data.weekdayWindow)
        : _ofTotals(history);
    String value(double mean) =>
        scored ? text.percent(mean) : text.typical(history, mean, data.rule);
    final timed = !scored && (history.type?.isTimed ?? false);
    final finding = profile.weakest ?? profile.strongest;
    return InsightTile(
      hero: true,
      title: l10n.insightsWeekdays,
      caption: l10n.insightsLastWeeks(WeekdayProfile.windowDays ~/ 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!profile.isReady)
            InsightNote(l10n.insightsWeekdaysLater)
          else ...<Widget>[
            ChartPick<int>(
              onPick: (index) {
                if (index == null) return;
                final bucket = profile.buckets[index];
                openRecordsBehind(
                  context,
                  title: text.weekday(bucket.weekday),
                  trackerIds: <String>[?history?.id],
                  days: bucket.values.keys,
                );
              },
              builder: (context, onSelected) => BarChart(
                points: <ChartPoint>[
                  for (final bucket in profile.buckets)
                    ChartPoint(
                      value: switch (bucket.mean) {
                        null => null,
                        final mean when scored => mean * 100,
                        final mean when timed => mean / 3600,
                        final mean => mean,
                      },
                      label: text.weekday(bucket.weekday),
                      valueLabel: bucket.mean == null ? '' : value(bucket.mean!),
                      axisLabel: text.dates.weekday(LogicalDate(2024, 1, bucket.weekday)),
                    ),
                ],
                semanticLabel: <String>[
                  for (final bucket in profile.buckets)
                    if (bucket.mean case final mean?)
                      l10n.analyticsFieldValue(text.weekday(bucket.weekday), value(mean)),
                ].join(l10n.analyticsListSeparator),
                color: history == null ? AppColors.ink : Color(history.tracker.color),
                maxY: scored ? 100 : null,
                onSelected: onSelected,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            InsightNote(
              finding == null
                  ? l10n.insightsNoWeekday
                  : profile.weakest != null
                  ? l10n.insightsWeekdayWeak(
                      text.weekday(finding.weekday),
                      value(finding.mean),
                      value(finding.rest),
                    )
                  : l10n.insightsWeekdayStrong(
                      text.weekday(finding.weekday),
                      value(finding.mean),
                      value(finding.rest),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  WeekdayProfile _ofTotals(TrackerHistory history) {
    final totals = history.totals(data.weekdayWindow.first, data.weekdayWindow.last);
    final mean = totals.isEmpty ? 0.0 : meanOf(totals.values);
    return WeekdayProfile.of(totals, minDifference: mean.abs() * 0.15);
  }
}

class _Hours extends StatelessWidget {
  const _Hours({super.key, required this.data, required this.history});

  final InsightsData data;
  final TrackerHistory? history;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    final history = this.history;
    final profile = history == null
        ? data.hours
        : HourProfile.of(<TrackerHistory>[history], data.hourWindow, data.rule);
    final isSession = profile.source == HourSource.sessions;
    final peak = profile.peak;
    // From the hour the day starts at, as everywhere else.
    final order = <int>[for (var i = 0; i < 24; i++) (i + data.rule.startHour) % 24];
    final total = profile.weights.fold<double>(0, (sum, w) => sum + w);
    String value(int hour) => isSession
        ? text.dates.duration(profile.weights[hour] * 60)
        : text.percent(total == 0 ? 0 : profile.weights[hour] / total);
    return InsightTile(
      title: isSession ? l10n.insightsHoursOf : l10n.insightsHoursLogged,
      caption: l10n.insightsLastWeeks(HourProfile.windowDays ~/ 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!profile.isReady)
            InsightNote(l10n.insightsHoursLater)
          else ...<Widget>[
            BarChart(
              points: <ChartPoint>[
                for (final (i, hour) in order.indexed)
                  ChartPoint(
                    value: isSession
                        ? profile.weights[hour] / 60
                        : profile.weights[hour] / total * 100,
                    label: text.hour(hour),
                    valueLabel: value(hour),
                    axisLabel: i % 6 == 0 ? text.hour(hour) : '',
                  ),
              ],
              semanticLabel: peak == null
                  ? l10n.insightsNoHour
                  : l10n.insightsPeak(text.hours(peak), text.percent(peak.share)),
              color: history == null ? AppColors.ink : Color(history.tracker.color),
              showAxis: true,
            ),
            const SizedBox(height: AppSpacing.sm),
            InsightNote(
              peak == null
                  ? l10n.insightsNoHour
                  : l10n.insightsPeak(text.hours(peak), text.percent(peak.share)),
            ),
            if (!isSession) InsightNote(l10n.insightsLoggedNote, quiet: true),
          ],
        ],
      ),
    );
  }
}
