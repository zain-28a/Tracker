import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../app/push_page.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/reports/report_service.dart';
import '../../../domain/insights/date_span.dart';
import '../../../domain/reports/reports.dart';
import '../../../ui/controls/controls.dart';
import '../../planning/day_watcher.dart';
import '../report_words.dart';
import '../week_review_screen.dart';

/// On the first day of a week, Today offers the review of the week that has
/// ended, until it is gone through or put aside. It takes no room otherwise.
class WeekReviewTile extends StatefulWidget {
  /// Creates the tile.
  const WeekReviewTile({super.key, this.leads = false});

  /// Whether it stands first, with its gap below instead of above.
  final bool leads;

  @override
  State<WeekReviewTile> createState() => _WeekReviewTileState();
}

class _WeekReviewTileState extends State<WeekReviewTile> {
  late final AppServices _app = AppScope.of(context);
  late final DayWatcher _day = DayWatcher(_app.clock, _app.settings);
  late final StreamSubscription<void> _reviews;
  OpenReport? _report;
  int _asked = 0;

  DateSpan get _week => DateSpan.weekOf(DateSpan.weekOf(_day.date).first.previous);

  @override
  void initState() {
    super.initState();
    _day.addListener(_check);
    // The first answer comes at once, the next ones after each change.
    _reviews = _app.weekReviews.watchAll().listen((_) => _check());
  }

  Future<void> _check() async {
    final asked = ++_asked;
    final isFirstDay = DateSpan.weekOf(_day.date).first == _day.date;
    final report = isFirstDay && await _app.weekReviews.isOpen(_week.first)
        ? await _app.reports.open(ReportKind.week, _week.first)
        : null;
    if (mounted && asked == _asked) setState(() => _report = report);
  }

  @override
  void dispose() {
    _day.dispose();
    unawaited(_reviews.cancel());
    super.dispose();
  }

  Future<void> _dismiss() async {
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final undo = await _app.weekReviews.dismiss(_week.first);
    toasts.show(
      UndoToastData(message: l10n.reviewDismissed, undoLabel: l10n.actionUndo, onUndo: undo.undo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    if (report == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.only(
        top: widget.leads ? 0 : AppSpacing.tileGap,
        bottom: widget.leads ? AppSpacing.tileGap : 0,
      ),
      child: DepthTile(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.reviewOffer(
                          reportDates(context, ReportKind.week, _week.first, _day.date),
                        ),
                        style: AppText.caption,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(report.text(reportLanguageOf(context)).headline, style: AppText.heading),
                    ],
                  ),
                ),
                IconCircleButton(
                  tone: CircleTone.plain,
                  icon: const GlyphIcon(Glyph.close, size: 11, color: AppColors.muted, stroke: 2),
                  semanticLabel: l10n.reviewDismiss,
                  onPressed: () => unawaited(_dismiss()),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: PrimaryButton.compact(
                label: l10n.reviewStart,
                onPressed: () => unawaited(
                  pushPage<void>(Navigator.of(context), (_) => WeekReviewScreen(week: _week.first)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
