import 'package:flutter/widgets.dart';

import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../domain/insights/insights.dart';
import '../../ui/controls/controls.dart';
import 'logic/insight_text.dart';
import 'logic/insights_controller.dart';
import 'records_behind_screen.dart';
import 'widgets/insight_page.dart';

/// Trackers that move together, the closest first.
class RelationsScreen extends StatelessWidget {
  /// Creates the page.
  const RelationsScreen({super.key, required this.controller});

  /// The insights, owned by the screen below.
  final InsightsController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final data = controller.data;
      return InsightPage(
        title: l10n.insightsRelations,
        main: <Widget>[
          if (data != null) ...<Widget>[
            if (data.relations.isEmpty)
              InsightNote(l10n.insightsNoRelations(Relations.minPairs))
            else
              for (final relation in data.relations)
                RelationTile(
                  key: ValueKey<String>('${relation.firstId} ${relation.secondId}'),
                  data: data,
                  relation: relation,
                  onPressed: () => pushPage<void>(
                    Navigator.of(context),
                    (_) => RelationScreen(
                      controller: controller,
                      firstId: relation.firstId,
                      secondId: relation.secondId,
                      lag: relation.lag,
                    ),
                  ),
                ),
            InsightNote(l10n.insightsNotACause, quiet: true),
          ],
        ],
      );
    },
  );
}

/// One relation: the two names, how close they are, and the second tracker on
/// days with more of the first and on the rest.
class RelationTile extends StatelessWidget {
  /// Creates the tile.
  const RelationTile({
    super.key,
    required this.data,
    required this.relation,
    this.onPressed,
    this.hero = false,
  });

  /// The data it was found in.
  final InsightsData data;

  /// The relation.
  final Relation relation;

  /// Opens it.
  final VoidCallback? onPressed;

  /// Whether it is the main tile of its page.
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    final first = data.history(relation.firstId)!;
    final second = data.history(relation.secondId)!;
    final split = relation.split;
    final color = Color(second.tracker.color);
    // Both bars on one scale, the longer one nearly full.
    final top = split.high > split.low ? split.high : split.low;
    Widget side(String label, double value) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(child: Text(label, style: AppText.caption)),
              const SizedBox(width: AppSpacing.sm),
              Text(text.typical(second, value, data.rule), style: AppText.rowTitle),
            ],
          ),
          const SizedBox(height: 6),
          ProgressTrack(value: top <= 0 ? 0 : value / top, color: color),
        ],
      ),
    );
    return DepthTile(
      hero: hero,
      onPressed: onPressed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            relation.lag == RelationLag.sameDay
                ? l10n.insightsPair(first.tracker.name, second.tracker.name)
                : l10n.insightsPairNext(first.tracker.name, second.tracker.name),
            style: AppText.tileTitle,
          ),
          const SizedBox(height: 2),
          Text(
            l10n.insightsLink(relation.pairs, text.strength(relation.strength)),
            style: AppText.meta,
          ),
          side(_more(context, first, relation), split.high),
          side(l10n.insightsOtherDays, split.low),
        ],
      ),
    );
  }

  static String _more(BuildContext context, TrackerHistory first, Relation relation) {
    final l10n = context.l10n;
    final name = first.tracker.name;
    final next = relation.lag == RelationLag.nextDay;
    if (relation.split.isDone) {
      return next ? l10n.insightsAfterDone(name) : l10n.insightsWithDone(name);
    }
    if (first.measure == MeasureKind.clock) {
      return next ? l10n.insightsAfterLater(name) : l10n.insightsWithLater(name);
    }
    return next ? l10n.insightsAfterMore(name) : l10n.insightsWithMore(name);
  }
}

/// One relation with the days behind either side of it.
class RelationScreen extends StatelessWidget {
  /// Creates the page.
  const RelationScreen({
    super.key,
    required this.controller,
    required this.firstId,
    required this.secondId,
    required this.lag,
  });

  /// The insights, owned by a screen below.
  final InsightsController controller;

  /// The tracker the days are divided by.
  final String firstId;

  /// The tracker looked at on them.
  final String secondId;

  /// Same day or next day.
  final RelationLag lag;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final data = controller.data;
      final relation = data?.relations
          .where((r) => r.firstId == firstId && r.secondId == secondId && r.lag == lag)
          .firstOrNull;
      return InsightPage(
        title: l10n.insightsRelation,
        main: <Widget>[
          if (data != null)
            if (relation == null)
              InsightNote(l10n.insightsRelationGone)
            else ...<Widget>[
              RelationTile(data: data, relation: relation, hero: true),
              InsightNote(l10n.insightsNotACause),
              GroupedList(
                header: l10n.insightsDaysBehind,
                children: <Widget>[
                  _days(
                    context,
                    data,
                    RelationTile._more(context, data.history(firstId)!, relation),
                    relation.split.highDays,
                  ),
                  _days(context, data, l10n.insightsOtherDays, relation.split.lowDays),
                ],
              ),
              InsightNote(l10n.insightsRelationHow(Relations.windowDays), quiet: true),
            ],
        ],
      );
    },
  );

  Widget _days(BuildContext context, InsightsData data, String label, List<LogicalDate> days) =>
      GroupedRow(
        title: label,
        value: context.l10n.insightsDays(days.length),
        showChevron: true,
        onPressed: () => openRecordsBehind(
          context,
          title: data.history(secondId)!.tracker.name,
          note: label,
          trackerIds: <String>[secondId, if (lag == RelationLag.sameDay) firstId],
          days: days,
        ),
      );
}
