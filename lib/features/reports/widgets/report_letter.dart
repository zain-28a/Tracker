import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/reports/report_service.dart';
import '../../../domain/reports/reports.dart';
import '../../../ui/controls/controls.dart';
import '../../insights/records_behind_screen.dart';
import '../report_words.dart';

/// A report as a letter: its days, its headline, and paragraphs whose
/// sentences open the records they rest on.
class ReportLetter extends StatefulWidget {
  /// Creates the letter.
  const ReportLetter({super.key, required this.report});

  /// The report.
  final OpenReport report;

  /// The running text: a little larger and more open than elsewhere, since it
  /// is read and not glanced at.
  static final TextStyle body = AppText.body.copyWith(
    fontSize: 16.5,
    height: 1.7,
    color: AppColors.ink,
  );

  @override
  State<ReportLetter> createState() => _ReportLetterState();
}

class _ReportLetterState extends State<ReportLetter> {
  final List<TapGestureRecognizer> _taps = <TapGestureRecognizer>[];

  void _forget() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _forget();
    super.dispose();
  }

  void _open(ReportSentence sentence) {
    final fact = sentence.fact;
    FeedbackScope.of(context).play(FeedbackToken.selection);
    openRecordsBehind(
      context,
      title: context.l10n.reportsBehind,
      note: sentence.text,
      trackerIds: <String>[?fact.trackerId, ?fact.otherId],
      days: fact.days.isEmpty && fact.taskIds.isEmpty ? widget.report.facts.span.days : fact.days,
      taskIds: fact.taskIds,
    );
  }

  /// The sentence, with the names of trackers standing out.
  InlineSpan _span(ReportSentence sentence, {required bool last}) {
    final names = <String>{
      for (final value in sentence.fact.values.values)
        if (value case NameValue(:final name) || DaysWithValue(:final name))
          ReportLanguage.isolate(name),
    };
    // A closing word rests on nothing that could be opened.
    final opens = sentence.fact.kind.role != ReportRole.closing || sentence.fact.taskIds.isNotEmpty;
    TapGestureRecognizer? tap;
    if (opens) {
      tap = TapGestureRecognizer()..onTap = () => _open(sentence);
      _taps.add(tap);
    }
    final parts = <InlineSpan>[];
    var rest = sentence.text;
    while (rest.isNotEmpty) {
      var at = -1;
      var found = '';
      for (final name in names) {
        final index = rest.indexOf(name);
        if (index >= 0 && (at < 0 || index < at)) {
          at = index;
          found = name;
        }
      }
      if (at < 0) {
        parts.add(TextSpan(text: rest, recognizer: tap));
        break;
      }
      if (at > 0) parts.add(TextSpan(text: rest.substring(0, at), recognizer: tap));
      parts.add(
        TextSpan(
          text: found,
          recognizer: tap,
          style: AppText.weighted(ReportLetter.body, FontWeight.w600),
        ),
      );
      rest = rest.substring(at + found.length);
    }
    return TextSpan(
      children: <InlineSpan>[
        ...parts,
        if (!last) const TextSpan(text: ' '),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    _forget();
    final report = widget.report;
    final text = report.text(reportLanguageOf(context));
    return DepthTile(
      hero: true,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            reportDates(
              context,
              report.facts.kind,
              report.facts.span.first,
              AppScope.of(context).today,
            ),
            style: AppText.caption,
          ),
          const SizedBox(height: AppSpacing.xs),
          Semantics(header: true, child: Text(text.headline, style: AppText.title)),
          for (final paragraph in text.paragraphs) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  for (final (i, sentence) in paragraph.indexed)
                    _span(sentence, last: i == paragraph.length - 1),
                ],
              ),
              style: ReportLetter.body,
            ),
          ],
        ],
      ),
    );
  }
}
