import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/models/models.dart';
import '../../../ui/controls/controls.dart';
import '../../entry/entry_sheet.dart';
import '../logic/analytics_text.dart';

/// The entries behind a period or behind one mark of a chart, newest first.
/// Tapping one opens it in the entry sheet.
class EntryList extends StatefulWidget {
  /// Creates the list.
  const EntryList({
    super.key,
    required this.tracker,
    required this.entries,
    required this.today,
    this.picked,
    this.onShowAll,
  });

  /// The tracker the entries belong to.
  final Tracker tracker;

  /// The entries, newest first, skipped-day markers included.
  final List<Entry> entries;

  /// The current logical day.
  final LogicalDate today;

  /// The dates of the chosen chart mark in words, or `null` when the list
  /// covers the whole period.
  final String? picked;

  /// Lets go of the chosen mark.
  final VoidCallback? onShowAll;

  /// How many rows are shown at first and added each time.
  static const int page = 30;

  @override
  State<EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<EntryList> {
  int _shown = EntryList.page;

  @override
  void didUpdateWidget(EntryList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.picked != widget.picked) _shown = EntryList.page;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = AnalyticsText.of(context);
    final picked = widget.picked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ConstrainedBox(
          // The same height with and without the button.
          constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.tilePadding),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    header: true,
                    liveRegion: picked != null,
                    child: Text(
                      picked == null ? l10n.analyticsEntryCount : l10n.analyticsEntriesOf(picked),
                      style: AppText.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (picked != null)
                  GhostButton(
                    compact: true,
                    label: l10n.analyticsShowAll,
                    onPressed: widget.onShowAll,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (widget.entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tilePadding),
            child: Text(
              picked == null ? l10n.analyticsNothingLogged : l10n.analyticsNoEntriesHere,
              style: AppText.body,
            ),
          )
        else
          GroupedList(
            children: <Widget>[
              for (final entry in widget.entries.take(_shown))
                _EntryRow(
                  key: ValueKey<String>(entry.id),
                  entry: entry,
                  tracker: widget.tracker,
                  today: widget.today,
                  text: text,
                ),
            ],
          ),
        if (widget.entries.length > _shown) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Center(
            child: GhostButton(
              compact: true,
              label: l10n.analyticsShowMore,
              onPressed: () => setState(() => _shown += EntryList.page),
            ),
          ),
        ],
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    super.key,
    required this.entry,
    required this.tracker,
    required this.today,
    required this.text,
  });

  final Entry entry;
  final Tracker tracker;
  final LogicalDate today;
  final AnalyticsText text;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final day = text.day(entry.day, today: today);
    if (entry.isSkip) return GroupedRow(title: day, subtitle: l10n.analyticsSkipped);

    final primary = tracker.primaryField;
    final main = primary == null ? null : entry.values[primary.id];
    final isText = main is TextValue;
    final details = <String>[
      if (isText) day,
      if (entry.filled != null) l10n.autoFillEntry,
      if (main is TimeRangeValue)
        text.clockRange(main)
      else if (entry.filled == null &&
          tracker.entryMode == EntryMode.many &&
          _loggedOnItsDay(context))
        text.clock(_minutes(entry.loggedAt)),
      for (final field in tracker.fields)
        if (field.id != primary?.id)
          if (text.value(field, entry.values[field.id]) case final value?)
            l10n.analyticsFieldValue(
              AnalyticsText.isolate(field.name),
              AnalyticsText.isolate(value),
            ),
    ];
    final value = primary == null ? null : text.value(primary, main, snapshot: entry.snapshot);
    return GroupedRow(
      title: isText && value != null ? value : day,
      subtitle: details.isEmpty ? null : details.join(l10n.analyticsListSeparator),
      value: isText ? null : value,
      showChevron: true,
      onPressed: () => showEntrySheet(
        context,
        trackerId: tracker.id,
        day: AppScope.of(context).logicalDay.startOf(entry.day),
        entryId: entry.id,
      ),
    );
  }

  /// An entry logged for an earlier day has no time of its own.
  bool _loggedOnItsDay(BuildContext context) =>
      AppScope.of(context).logicalDay.dateOf(entry.loggedAt) == entry.day;

  static int _minutes(DateTime instant) {
    final local = instant.toLocal();
    return local.hour * 60 + local.minute;
  }
}
