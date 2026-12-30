import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../arrange/arrange_list.dart';
import '../arrange/arrange_trigger.dart';
import '../health/health_tile.dart';
import '../insights/logic/insights_controller.dart';
import '../insights/widgets/insights_section.dart';
import '../screen_time/screen_time_tile.dart';
import '../shell/shell_destinations.dart';
import '../shell/shell_metrics.dart';
import '../shell/shell_scope.dart';
import '../trackers/tracker_editor_screen.dart';
import 'logic/analytics_controller.dart';
import 'logic/analytics_report.dart';
import 'logic/analytics_text.dart';
import 'logic/summary.dart';
import 'tracker_detail_screen.dart';
import 'widgets/adherence_hero.dart';
import 'widgets/analytics_layout.dart';
import 'widgets/breakdown.dart';
import 'widgets/period_bar.dart';

/// The sections of the overview, in their default order. The user may reorder
/// and hide them.
enum AnalyticsSection { adherence, summary, breakdown, insights, health, screenTime }

/// How the user is doing over a day, a week, a month or a year: overall
/// adherence first, one sentence about it, then each category and tracker.
class AnalyticsScreen extends StatefulWidget {
  /// Creates the screen.
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late final AnalyticsController _controller = AnalyticsController(AppScope.of(context));

  /// Kept here, not in the sections that show it: they come and go when the
  /// screen is arranged or resized, while a page opened from them stays.
  /// Nothing is read before one of them asks.
  InsightsController get _insights => _records ??= InsightsController(AppScope.of(context));
  InsightsController? _records;

  @override
  void dispose() {
    _records?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _openTracker(String id) => pushPage<void>(
    Navigator.of(context),
    (_) => TrackerDetailScreen(trackerId: id, initialPeriod: _controller.period.kind),
  );

  bool _arranging = false;

  void _arrange(bool on) => setState(() => _arranging = on);

  void _createTracker() =>
      pushPage<void>(Navigator.of(context), (_) => const TrackerEditorScreen());

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final report = _controller.report;
      // Sleep and heart rate need no tracker.
      if (report != null && !report.hasTrackers) {
        return LayoutBuilder(
          builder: (context, constraints) => Padding(
            padding: ShellMetrics.scrollPadding(context, constraints.maxWidth),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      DepthTile(
                        hero: true,
                        child: EmptyState(
                          glowing: true,
                          message: context.l10n.analyticsEmpty,
                          actionLabel: context.l10n.analyticsCreateTracker,
                          onAction: _createTracker,
                        ),
                      ),
                      if (_showsHealth(context)) ...const <Widget>[
                        SizedBox(height: AppSpacing.tileGap),
                        HealthTile(),
                      ],
                      if (_showsScreenTime(context)) ...const <Widget>[
                        SizedBox(height: AppSpacing.tileGap),
                        ScreenTimeTile(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }
      return ShellPlace(
        name: ShellTab.analytics,
        onBack: _arranging ? () => _arrange(false) : null,
        child: _overview(context, report),
      );
    },
  );

  bool _showsHealth(BuildContext context) =>
      AppScope.settingsOf(context).healthEnabled && AppScope.of(context).health.isSupported;

  bool _showsScreenTime(BuildContext context) =>
      AppScope.settingsOf(context).screenTimeEnabled &&
      AppScope.of(context).screenTimeSource.isSupported;

  Widget _overview(BuildContext context, AnalyticsReport? report) {
    final layout = AppScope.settingsOf(context).analyticsLayout;
    if (_arranging) {
      final l10n = context.l10n;
      return AnalyticsLayout(
        top: ArrangeList<AnalyticsSection>(
          sections: <AnalyticsSection>[
            for (final section in AnalyticsSection.values)
              if ((section != AnalyticsSection.health || _showsHealth(context)) &&
                  (section != AnalyticsSection.screenTime || _showsScreenTime(context)))
                section,
          ],
          layout: layout,
          label: (section) => switch (section) {
            AnalyticsSection.adherence => l10n.arrangeAdherence,
            AnalyticsSection.summary => l10n.arrangeSummary,
            AnalyticsSection.breakdown => l10n.arrangeBreakdown,
            AnalyticsSection.insights => l10n.arrangeInsights,
            AnalyticsSection.health => l10n.healthTitle,
            AnalyticsSection.screenTime => l10n.screenTimeTitle,
          },
          onChanged: (next) =>
              AppScope.of(context).settings.update((s) => s.copyWith(analyticsLayout: next)),
          onDone: () => _arrange(false),
        ),
        main: const <Widget>[],
      );
    }
    Widget? contentOf(AnalyticsSection section) => switch (section) {
      AnalyticsSection.adherence => AdherenceHero(report: report!),
      AnalyticsSection.summary => switch (Summary.of(report!)) {
        final summary? => _SummaryLine(summary, report),
        _ => null,
      },
      // Tasks stand under the trackers, counted apart (owner decision 24).
      AnalyticsSection.breakdown => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (report!.categories.isNotEmpty)
            Breakdown(categories: report.categories, onTracker: _openTracker),
          TasksAdherenceRow(controller: _insights, period: report.period),
        ],
      ),
      AnalyticsSection.insights => InsightsSection(controller: _insights),
      AnalyticsSection.health => _showsHealth(context) ? const HealthTile() : null,
      AnalyticsSection.screenTime => _showsScreenTime(context) ? const ScreenTimeTile() : null,
    };
    // On a wide screen the breakdown stands beside the rest.
    final main = <Widget>[], side = <Widget>[];
    var breakdownFirst = false;
    if (report != null) {
      for (final section in layout.shown(AnalyticsSection.values)) {
        final content = contentOf(section);
        if (content == null) continue;
        final block = ArrangeTrigger(
          key: ValueKey<AnalyticsSection>(section),
          onArrange: () => _arrange(true),
          child: content,
        );
        if (section == AnalyticsSection.breakdown || section == AnalyticsSection.insights) {
          if (side.isEmpty) breakdownFirst = main.isEmpty;
          side.add(block);
        } else {
          main.add(block);
        }
      }
    }
    return AnalyticsLayout(
      // Nothing is drawn in place of data that is a few frames away.
      top: PeriodBar(controller: _controller),
      main: main,
      side: side,
      sideFirst: breakdownFirst,
      // Between the blocks on a phone, the breakdown keeps its place.
      order: <Widget>[
        for (final section in layout.shown(AnalyticsSection.values))
          for (final block in <Widget>[...main, ...side])
            if (block.key == ValueKey<AnalyticsSection>(section)) block,
      ],
      foot: report == null
          ? null
          : Column(
              children: <Widget>[
                if (main.isEmpty && side.isEmpty && layout.hidden.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.tileGap),
                    child: DepthTile(child: EmptyState(message: context.l10n.arrangeAllHidden)),
                  ),
                ArrangeButton(onPressed: () => _arrange(true)),
              ],
            ),
    );
  }
}

/// One plain sentence about the period.
class _SummaryLine extends StatelessWidget {
  const _SummaryLine(this.summary, this.report);

  final Summary summary;
  final AnalyticsReport report;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    child: Text(
      AnalyticsText.of(context).summary(summary, report.period.kind),
      style: AppText.body,
    ),
  );
}
