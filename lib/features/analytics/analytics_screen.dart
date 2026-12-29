import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../ui/controls/controls.dart';
import '../insights/widgets/insights_section.dart';
import '../shell/shell_metrics.dart';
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openTracker(String id) => pushPage<void>(
    Navigator.of(context),
    (_) => TrackerDetailScreen(trackerId: id, initialPeriod: _controller.period.kind),
  );

  void _createTracker() =>
      pushPage<void>(Navigator.of(context), (_) => const TrackerEditorScreen());

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final report = _controller.report;
      if (report != null && !report.hasTrackers) {
        return LayoutBuilder(
          builder: (context, constraints) => Padding(
            padding: ShellMetrics.scrollPadding(context, constraints.maxWidth),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SingleChildScrollView(
                  child: DepthTile(
                    hero: true,
                    child: EmptyState(
                      glowing: true,
                      message: context.l10n.analyticsEmpty,
                      actionLabel: context.l10n.analyticsCreateTracker,
                      onAction: _createTracker,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      return AnalyticsLayout(
        // Nothing is drawn in place of data that is a few frames away.
        top: PeriodBar(controller: _controller),
        main: <Widget>[
          if (report != null) ...<Widget>[
            AdherenceHero(report: report),
            if (Summary.of(report) case final summary?) _SummaryLine(summary, report),
          ],
        ],
        side: <Widget>[
          if (report != null && report.categories.isNotEmpty)
            Breakdown(categories: report.categories, onTracker: _openTracker),
          if (report != null) TasksAdherenceRow(period: report.period),
          if (report != null) const InsightsSection(),
        ],
      );
    },
  );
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
