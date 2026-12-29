import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../core/time/logical_day.dart';
import '../../data/reports/report_service.dart';
import '../../domain/reports/reports.dart';
import '../../ui/controls/controls.dart';
import '../analytics/widgets/figure.dart';
import '../insights/logic/insight_text.dart';
import '../insights/widgets/insight_page.dart';
import '../settings/backup/backup_files.dart';
import 'report_image.dart';
import 'report_words.dart';
import 'week_review_screen.dart';
import 'widgets/report_letter.dart';

/// What was just done with a report.
enum _Done { copied, saved }

/// One report: the letter, its key figures, what the user wrote about the
/// week, and ways to take it elsewhere.
class ReportScreen extends StatefulWidget {
  /// Creates the page of the [kind] period that starts on [first].
  const ReportScreen({
    super.key,
    required this.kind,
    required this.first,
    this.files = const SystemBackupFiles(),
  });

  /// A week or a month.
  final ReportKind kind;

  /// Any day of the period.
  final LogicalDate first;

  /// Saves the picture.
  final BackupFiles files;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late final AppServices _app = AppScope.of(context);
  OpenReport? _report;
  WeekReview? _review;
  bool _isRead = false;
  _Done? _done;
  Timer? _quiet;
  late final StreamSubscription<void> _reviews;

  @override
  void initState() {
    super.initState();
    _reviews = _app.weekReviews.watchAll().listen((all) {
      final week = reportSpan(ReportKind.week, widget.first).first;
      if (mounted) {
        setState(() => _review = all.where((review) => review.week == week).firstOrNull);
      }
    });
    unawaited(_read());
  }

  @override
  void dispose() {
    _quiet?.cancel();
    unawaited(_reviews.cancel());
    super.dispose();
  }

  Future<void> _read() async {
    final report = await _app.reports.open(widget.kind, widget.first);
    if (!mounted) return;
    setState(() {
      _report = report;
      _isRead = true;
    });
  }

  String _plain(OpenReport report) =>
      '${reportDates(context, widget.kind, widget.first, _app.today)}\n\n'
      '${report.text(reportLanguageOf(context)).plain}';

  Future<void> _copy(OpenReport report) async {
    await Clipboard.setData(ClipboardData(text: _plain(report)));
    if (!mounted) return;
    _say(_Done.copied);
  }

  Future<void> _saveImage(OpenReport report) async {
    final bytes = await paintReport(
      text: report.text(reportLanguageOf(context)),
      dates: reportDates(context, widget.kind, widget.first, _app.today),
      appName: context.l10n.appName,
      direction: Directionality.of(context),
    );
    final saved = await widget.files.save(
      fileName: 'disciline-${widget.kind.name}-${report.facts.span.first}.png',
      bytes: bytes,
      mimeType: 'image/png',
    );
    if (!mounted || !saved) return;
    _say(_Done.saved);
  }

  /// Lets the button itself say that it is done, for a moment.
  void _say(_Done done) {
    _app.feedback.play(FeedbackToken.success);
    setState(() => _done = done);
    _quiet?.cancel();
    _quiet = Timer(const Duration(seconds: 3), () => setState(() => _done = null));
  }

  Future<void> _write() async {
    await pushPage<void>(
      Navigator.of(context),
      (_) => WeekReviewScreen(week: widget.first, startsAt: ReviewStep.reflection),
    );
  }

  Future<void> _delete(WeekReview review) async {
    final toasts = UndoToastHost.of(context);
    final l10n = context.l10n;
    final undo = await _app.weekReviews.delete(review.id);
    toasts.show(
      UndoToastData(
        message: l10n.reportsReflectionDeleted,
        undoLabel: l10n.actionUndo,
        onUndo: undo.undo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final report = _report;
    return InsightPage(
      title: widget.kind == ReportKind.week ? l10n.reportsWeekTitle : l10n.reportsMonthTitle,
      main: <Widget>[
        if (report != null) ...<Widget>[
          ReportLetter(report: report),
          InsightNote(l10n.reportsTapHint, quiet: true),
        ] else if (_isRead)
          InsightNote(l10n.reportsNothing),
      ],
      side: <Widget>[
        if (report != null) ...<Widget>[
          _figures(context, report),
          if (widget.kind == ReportKind.week) _reflection(context),
          Row(
            children: <Widget>[
              Expanded(
                child: GhostButton(
                  label: _done == _Done.copied ? l10n.reportsCopied : l10n.reportsCopy,
                  onPressed: () => unawaited(_copy(report)),
                ),
              ),
              const SizedBox(width: AppSpacing.tileGap),
              Expanded(
                child: GhostButton(
                  label: _done == _Done.saved ? l10n.reportsImageSaved : l10n.reportsSaveImage,
                  onPressed: () => unawaited(_saveImage(report)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _figures(BuildContext context, OpenReport report) {
    final l10n = context.l10n;
    final facts = report.facts;
    return BentoGrid(
      children: <Widget>[
        if (facts.adherence case final adherence?)
          BentoItem.half(
            child: FigureTile(
              caption: l10n.analyticsOverall,
              figure: Figure(
                parts: <FigurePart>[
                  FigurePart((adherence * 100).round(), unit: l10n.analyticsPercentSign),
                ],
                semanticLabel: InsightText.of(context).percent(adherence),
              ),
            ),
          ),
        BentoItem.half(
          child: FigureTile(
            caption: l10n.reportsActiveDays,
            figure: Figure(
              parts: <FigurePart>[
                FigurePart(facts.activeDays, unit: l10n.insightsOfCount(facts.span.length)),
              ],
              semanticLabel: l10n.insightsOfPlanned(facts.activeDays, facts.span.length),
            ),
          ),
        ),
      ],
    );
  }

  Widget _reflection(BuildContext context) {
    final l10n = context.l10n;
    final review = _review;
    final hasWords = review?.hasReflection ?? false;
    return DepthTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(header: true, child: Text(l10n.reportsReflection, style: AppText.tileTitle)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            hasWords ? review!.reflection.trim() : l10n.reportsNoReflection,
            style: hasWords ? AppText.body : AppText.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              GhostButton(
                compact: true,
                label: hasWords ? l10n.actionEdit : l10n.reportsWrite,
                onPressed: () => unawaited(_write()),
              ),
              if (hasWords) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                GhostButton(
                  compact: true,
                  label: l10n.actionDelete,
                  onPressed: () => unawaited(_delete(review!)),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
