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
import '../report_words.dart';
import '../reports_archive_screen.dart';

/// The way to the reports from Analytics: the headline of the last one.
class ReportsTile extends StatefulWidget {
  /// Creates the tile.
  const ReportsTile({super.key, this.records});

  /// The records as they are now; the latest report is read again when this
  /// changes.
  final Object? records;

  @override
  State<ReportsTile> createState() => _ReportsTileState();
}

class _ReportsTileState extends State<ReportsTile> {
  late final AppServices _app = AppScope.of(context);
  OpenReport? _latest;
  bool _isRead = false;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  @override
  void didUpdateWidget(ReportsTile old) {
    super.didUpdateWidget(old);
    if (old.records != widget.records) unawaited(_read());
  }

  Future<void> _read() async {
    final lastWeek = DateSpan.weekOf(_app.today).first.previous;
    final latest = await _app.reports.open(ReportKind.week, lastWeek);
    if (!mounted) return;
    setState(() {
      _latest = latest;
      _isRead = true;
    });
  }

  Future<void> _open() async {
    await pushPage<void>(Navigator.of(context), (_) => const ReportsArchiveScreen());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final latest = _latest;
    final headline = latest?.text(reportLanguageOf(context)).headline;
    final line = latest == null
        ? _isRead
              ? l10n.reportsFirstComes
              : ''
        : reportDates(context, ReportKind.week, latest.facts.span.first, _app.today);
    return DepthTile(
      semanticLabel: <String>[l10n.reportsTitle, ?headline, line].join('. '),
      onPressed: () => unawaited(_open()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(l10n.reportsTitle, style: AppText.caption)),
              Transform.flip(
                flipX: Directionality.of(context) == TextDirection.rtl,
                child: const GlyphIcon(
                  Glyph.chevron,
                  size: 12,
                  color: AppColors.faint,
                  stroke: 1.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (headline != null) Text(headline, style: AppText.heading),
          Text(line, style: AppText.meta),
        ],
      ),
    );
  }
}
