import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/models.dart';
import '../../domain/notes/note.dart' show NoteLink;
import '../../ui/controls/controls.dart';
import '../../ui/glass/glass.dart';
import '../auto_fill/auto_fill_notices.dart';
import '../shell/shell_metrics.dart';
import '../slots/notes_slot.dart';
import '../trackers/tracker_editor_screen.dart';
import 'logic/analytics_period.dart';
import 'logic/analytics_text.dart';
import 'logic/tracker_detail_controller.dart';
import 'logic/tracker_report.dart';
import 'widgets/analytics_layout.dart';
import 'widgets/entry_list.dart';
import 'widgets/period_bar.dart';
import 'widgets/tracker_hero.dart';
import 'widgets/tracker_tiles.dart';

/// Everything about one tracker over a period: its figure and chart, the
/// small figures that suit its primary field, its year and its entries.
class TrackerDetailScreen extends StatefulWidget {
  /// Creates the page of the tracker with [trackerId].
  const TrackerDetailScreen({
    super.key,
    required this.trackerId,
    this.initialPeriod = PeriodKind.week,
  });

  /// The tracker to show.
  final String trackerId;

  /// The length of the period shown first; it is the one that holds today.
  final PeriodKind initialPeriod;

  @override
  State<TrackerDetailScreen> createState() => _TrackerDetailScreenState();
}

class _TrackerDetailScreenState extends State<TrackerDetailScreen> {
  late final TrackerDetailController _controller = TrackerDetailController(
    AppScope.of(context),
    trackerId: widget.trackerId,
    kind: widget.initialPeriod,
  );
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _underBar = ValueNotifier<bool>(false);

  /// The days behind the chosen chart mark.
  (LogicalDate, LogicalDate)? _picked;
  late AnalyticsPeriod _pickedIn = _controller.period;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _underBar.value = _scroll.offset > 0.5);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _underBar.dispose();
    super.dispose();
  }

  void _pick(LogicalDate? first, [LogicalDate? last]) => setState(() {
    _picked = first == null ? null : (first, last ?? first);
    _pickedIn = _controller.period;
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.black,
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Stack(
        children: <Widget>[
          Positioned.fill(
            child: _controller.isGone
                ? Center(child: EmptyState(message: context.l10n.analyticsTrackerGone))
                : _content(context),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: ShellMetrics.contentMaxWidth),
                child: ValueListenableBuilder<bool>(
                  valueListenable: _underBar,
                  builder: (context, underneath, _) => _bar(context, underneath),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _bar(BuildContext context, bool underneath) {
    final l10n = context.l10n;
    final tracker = _controller.tracker;
    return GlassTopBar(
      contentUnderneath: underneath,
      leading: Row(
        children: <Widget>[
          IconCircleButton(
            // The bar runs left to right in both languages: back points left.
            icon: const Flip(child: GlyphIcon(Glyph.chevron, size: 16)),
            semanticLabel: l10n.actionBack,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (tracker != null)
            Expanded(
              child: ReadingDirection(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    header: true,
                    child: Text(
                      tracker.name,
                      style: AppText.heading.copyWith(shadows: glassTextShadows),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      trailing: tracker == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: AppSpacing.sm),
              child: ReadingDirection(
                child: GhostButton(
                  compact: true,
                  label: l10n.actionEdit,
                  onPressed: () => pushPage<void>(
                    Navigator.of(context),
                    (_) => TrackerEditorScreen(trackerId: tracker.id),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _content(BuildContext context) {
    final report = _controller.report;
    final text = AnalyticsText.of(context);
    // A choice belongs to the period it was made in.
    final picked = _pickedIn == _controller.period ? _picked : null;
    return AnalyticsLayout(
      controller: _scroll,
      inShell: false,
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AutoFillNotices.of(widget.trackerId),
          PeriodBar(controller: _controller),
        ],
      ),
      main: <Widget>[
        if (report != null) ...<Widget>[
          TrackerHero(report: report, onPick: (bucket) => _pick(bucket?.first, bucket?.last)),
          if (report.options.isNotEmpty)
            OptionList(options: report.options, color: Color(report.tracker.color)),
          if (TrackerFigures.hasAny(report, text)) TrackerFigures(report: report),
          YearTile(report: report, onPick: _pick),
        ],
      ],
      side: <Widget>[
        if (report != null) ...<Widget>[
          EntryList(
            tracker: report.tracker,
            entries: _entries(report, picked),
            today: report.today,
            picked: picked == null ? null : text.span(picked.$1, picked.$2, report.today),
            onShowAll: () => _pick(null),
          ),
          ?notesSlot.linked?.call(context, NoteLink.tracker(widget.trackerId)),
        ],
      ],
    );
  }

  static List<Entry> _entries(TrackerReport report, (LogicalDate, LogicalDate)? picked) {
    final first = picked?.$1 ?? report.period.first;
    final last = picked?.$2 ?? report.period.last;
    return <Entry>[
      for (final entry in report.entries)
        if (!entry.day.isBefore(first) && !entry.day.isAfter(last)) entry,
    ];
  }
}
