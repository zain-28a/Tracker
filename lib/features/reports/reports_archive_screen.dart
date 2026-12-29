import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/push_page.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/time/logical_day.dart';
import '../../domain/reports/reports.dart';
import '../../ui/controls/controls.dart';
import '../insights/logic/insight_text.dart';
import '../insights/widgets/insight_page.dart';
import '../planning/date_sheet.dart';
import 'report_screen.dart';
import 'report_words.dart';

/// Every report, weekly or monthly, the latest first, by year; a date finds
/// the one that covers it. What is missing is written while the page is open.
class ReportsArchiveScreen extends StatefulWidget {
  /// Creates the page.
  const ReportsArchiveScreen({super.key});

  @override
  State<ReportsArchiveScreen> createState() => _ReportsArchiveScreenState();
}

class _ReportsArchiveScreenState extends State<ReportsArchiveScreen> {
  static const int _page = 26;

  late final AppServices _app = AppScope.of(context);
  late final StreamSubscription<void> _following;
  ReportKind _kind = ReportKind.week;
  List<WrittenReport>? _reports;
  Set<LogicalDate> _reflected = const <LogicalDate>{};
  late final StreamSubscription<void> _reviews;
  int _shown = _page;

  /// The kinds that have been brought up to date.
  final Set<ReportKind> _written = <ReportKind>{};

  /// The date looked for, when no report covers it.
  LogicalDate? _missing;

  @override
  void initState() {
    super.initState();
    _following = _app.reports.watchAll().listen((all) {
      if (!mounted) return;
      setState(() => _reports = all..sort((a, b) => b.first.compareTo(a.first)));
    });
    _reviews = _app.weekReviews.watchAll().listen((all) {
      if (!mounted) return;
      setState(
        () => _reflected = <LogicalDate>{
          for (final review in all)
            if (review.hasReflection) review.week,
        },
      );
    });
    unawaited(_write(_kind));
  }

  Future<void> _write(ReportKind kind) async {
    if (_written.contains(kind)) return;
    await _app.reports.writeAll(kind, isWanted: () => mounted);
    if (mounted) setState(() => _written.add(kind));
  }

  @override
  void dispose() {
    unawaited(_following.cancel());
    unawaited(_reviews.cancel());
    super.dispose();
  }

  void _setKind(ReportKind kind) {
    setState(() {
      _kind = kind;
      _shown = _page;
      _missing = null;
    });
    unawaited(_write(kind));
  }

  void _open(LogicalDate first) => unawaited(
    pushPage<void>(Navigator.of(context), (_) => ReportScreen(kind: _kind, first: first)),
  );

  Future<void> _find() async {
    final choice = await showDateSheet(
      context,
      title: context.l10n.reportsFindTitle,
      value: null,
      allowsTime: false,
      allowsNone: false,
    );
    final date = choice?.date?.date;
    if (date == null || !mounted) return;
    final report = await _app.reports.open(_kind, date);
    if (!mounted) return;
    setState(() => _missing = report == null ? date : null);
    if (report != null) _open(report.facts.span.first);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final all = <WrittenReport>[
      for (final report in _reports ?? const <WrittenReport>[])
        if (report.kind == _kind) report,
    ];
    final shown = all.take(_shown).toList();
    final years = <int>{for (final report in shown) report.first.year};
    return InsightPage(
      title: l10n.reportsTitle,
      trailing: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.sm),
        child: GhostButton(
          compact: true,
          label: l10n.reportsFind,
          onPressed: () => unawaited(_find()),
        ),
      ),
      main: <Widget>[
        SegmentedControl<ReportKind>(
          segments: <Segment<ReportKind>>[
            Segment<ReportKind>(value: ReportKind.week, label: l10n.reportsWeekly),
            Segment<ReportKind>(value: ReportKind.month, label: l10n.reportsMonthly),
          ],
          selected: _kind,
          onChanged: _setKind,
        ),
        if (_missing case final missing?)
          InsightNote(l10n.reportsNoneFor(reportDates(context, _kind, missing, _app.today))),
        for (final year in years)
          GroupedList(
            header: '$year',
            children: <Widget>[
              for (final report in shown)
                if (report.first.year == year) _row(context, report),
            ],
          ),
        if (all.length > _shown)
          Center(
            child: GhostButton(
              compact: true,
              label: l10n.analyticsShowMore,
              onPressed: () => setState(() => _shown += _page),
            ),
          ),
        if (all.isEmpty && _written.contains(_kind))
          DepthTile(
            child: EmptyState(
              message: _kind == ReportKind.week ? l10n.reportsNoWeeks : l10n.reportsNoMonths,
            ),
          ),
      ],
    );
  }

  Widget _row(BuildContext context, WrittenReport report) {
    final l10n = context.l10n;
    final text = InsightText.of(context);
    return GroupedRow(
      key: ValueKey<String>(report.key),
      title: report.titles[reportLanguageOf(context).code] ?? '',
      subtitle: <String>[
        reportDates(context, report.kind, report.first, _app.today),
        if (report.kind == ReportKind.week && _reflected.contains(report.first))
          l10n.reportsHasReflection,
      ].join(l10n.analyticsListSeparator),
      value: report.adherence == null ? null : text.percent(report.adherence!),
      showChevron: true,
      onPressed: () => _open(report.first),
    );
  }
}
