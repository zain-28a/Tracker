import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../domain/insights/insights.dart';
import '../../ui/controls/controls.dart';
import '../../ui/charts/charts.dart';
import '../../core/theme/app_typography.dart';
import 'logic/insight_text.dart';
import 'logic/insights_controller.dart';
import 'records_behind_screen.dart';
import 'widgets/insight_page.dart';

/// Personal records: of all goals together, then of each tracker. Each opens
/// the days it was set on.
class RecordsScreen extends StatelessWidget {
  /// Creates the page.
  const RecordsScreen({super.key, required this.controller});

  /// The insights, owned by the screen below.
  final InsightsController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = context.l10n;
      final data = controller.data;
      return InsightPage(
        title: l10n.insightsRecords,
        main: <Widget>[
          if (data != null) ...<Widget>[
            if (data.overallRecords.isEmpty && data.trackerRecords.isEmpty)
              InsightNote(l10n.insightsNoRecords)
            else ...<Widget>[
              if (data.overallRecords.isNotEmpty) _overall(context, data),
              for (final MapEntry(key: history, value: records) in data.trackerRecords.entries)
                GroupedList(
                  header: history.tracker.name,
                  children: <Widget>[
                    for (final record in records) _row(context, data, history, record),
                  ],
                ),
              InsightNote(l10n.insightsRecordsNote, quiet: true),
            ],
          ],
        ],
      );
    },
  );

  Widget _overall(BuildContext context, InsightsData data) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    return BentoGrid(
      children: <Widget>[
        for (final record in data.overallRecords)
          BentoItem.half(
            child: DepthTile(
              hero: record == data.overallRecords.first,
              semanticLabel:
                  '${recordName(l10n, record.kind)}. ${_value(text, data, null, record)}. '
                  '${text.span(record.span, data.today)}',
              onPressed: () => _open(context, data, null, record),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(recordName(l10n, record.kind), style: AppText.caption),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      RollingNumber(
                        value: record.kind == RecordKind.bestWeek
                            ? (record.value * 100).round()
                            : record.value.round(),
                        style: AppText.figureLarge,
                        rollFrom: 0,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        record.kind == RecordKind.bestWeek
                            ? l10n.analyticsPercentSign
                            : l10n.analyticsDayUnit(record.value.round()),
                        style: AppText.caption,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(text.span(record.span, data.today), style: AppText.meta),
                ],
              ),
            ),
          ),
      ],
    );
  }

  static String _value(
    InsightText text,
    InsightsData data,
    TrackerHistory? history,
    PersonalRecord record,
  ) => switch (record.kind) {
    RecordKind.longestRun => text.l10n.insightsTimesInARow(record.value.round()),
    _ when history == null => text.percent(record.value),
    RecordKind.longestSession => text.dates.duration(record.value),
    _ => text.amount(history, record.value, data.rule),
  };

  Widget _row(
    BuildContext context,
    InsightsData data,
    TrackerHistory history,
    PersonalRecord record,
  ) {
    final text = InsightText.of(context);
    return GroupedRow(
      leading: ColorDot(color: Color(history.tracker.color)),
      title: recordName(context.l10n, record.kind),
      subtitle: text.span(record.span, data.today),
      value: _value(text, data, history, record),
      showChevron: true,
      onPressed: () => _open(context, data, history, record),
    );
  }

  void _open(
    BuildContext context,
    InsightsData data,
    TrackerHistory? history,
    PersonalRecord record,
  ) => openRecordsBehind(
    context,
    title: recordName(context.l10n, record.kind),
    trackerIds: <String>[?history?.id],
    days: record.span.days,
  );
}

/// The name of a kind of record.
String recordName(AppLocalizations l10n, RecordKind kind) => switch (kind) {
  RecordKind.bestDay => l10n.insightsBestDay,
  RecordKind.lowestDay => l10n.insightsLowestDay,
  RecordKind.bestWeek => l10n.insightsBestWeek,
  RecordKind.longestRun => l10n.insightsLongestRun,
  RecordKind.longestSession => l10n.insightsLongestSession,
};
