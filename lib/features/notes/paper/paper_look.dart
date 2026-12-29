import 'package:flutter/widgets.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/note_page.dart';
import '../../../domain/notes/styled_text.dart';
import '../../../ui/ink/ink.dart';

/// The colours and type of one kind of paper.
@immutable
class PaperLook {
  const PaperLook._({
    required this.tone,
    required this.paper,
    required this.ink,
    required this.soft,
    required this.faint,
    required this.print,
    required this.highlight,
  });

  /// The look of [page].
  factory PaperLook.of(NotePage page) => page.isLight ? light : dark;

  /// Black paper.
  static const PaperLook dark = PaperLook._(
    tone: InkTone.dark,
    paper: AppColors.black,
    ink: AppColors.ink,
    soft: AppColors.muted,
    faint: AppColors.faint,
    print: Color(0x21FFFFFF),
    highlight: Color(0x59FFD60A),
  );

  /// White paper, a little warm so that it does not glare.
  static const PaperLook light = PaperLook._(
    tone: InkTone.light,
    paper: Color(0xFFF6F5F1),
    ink: Color(0xFF17171A),
    soft: Color(0xFF66655F),
    faint: Color(0xFF908E86),
    print: Color(0x24000000),
    highlight: Color(0x99FFD84D),
  );

  /// How ink is shown on it.
  final InkTone tone;

  /// The sheet.
  final Color paper;

  /// Text.
  final Color ink;

  /// Text that matters less.
  final Color soft;

  /// Hints.
  final Color faint;

  /// The lines and dots printed on it.
  final Color print;

  /// Behind highlighted text.
  final Color highlight;

  /// The width of a sheet in its own units, which is that of every drawing.
  static const double sheetUnits = InkDocument.defaultPageWidth;

  /// The distance of the lines printed for [template], in sheet units, or
  /// `null` on blank paper.
  static double? stepOf(NoteTemplate template) => switch (template) {
    NoteTemplate.blank => null,
    NoteTemplate.ruled => InkStyle.ruleSpacing,
    NoteTemplate.grid || NoteTemplate.dotted => InkStyle.gridSpacing,
  };

  /// The title of the note.
  TextStyle get title => AppText.title.copyWith(color: ink, fontSize: 26);

  /// The text of a line in [style].
  TextStyle text(TextBlockStyle style) => style == TextBlockStyle.heading
      ? AppText.heading.copyWith(color: ink, fontSize: 20.5)
      : AppText.field.copyWith(color: ink, fontSize: 16.5, height: 1.55);

  /// Sets [style] on lines [step] pixels apart, as many of them as it needs.
  static TextStyle onLines(TextStyle style, double? step) {
    if (step == null) return style;
    final size = style.fontSize!;
    final lines = (size * 1.22 / step).ceil();
    return style.copyWith(height: lines * step / size);
  }

  /// The spans of [text], with [underlined] marked as being composed.
  List<InlineSpan> spansOf(StyledText text, TextStyle base, {(int, int)? underlined}) {
    final spans = <InlineSpan>[];
    var at = 0;
    for (final run in text.runs) {
      final end = at + run.text.length;
      final style = _styleOf(run.marks, base);
      final (from, to) = underlined ?? (0, 0);
      final cuts = <int>{at, from.clamp(at, end), to.clamp(at, end), end}.toList()..sort();
      for (var i = 0; i + 1 < cuts.length; i++) {
        final composing = cuts[i] >= from && cuts[i] < to;
        spans.add(
          TextSpan(
            text: text.text.substring(cuts[i], cuts[i + 1]),
            style: composing
                ? (style ?? const TextStyle()).copyWith(decoration: TextDecoration.underline)
                : style,
          ),
        );
      }
      at = end;
    }
    return spans;
  }

  TextStyle? _styleOf(Set<TextMarkType> marks, TextStyle base) {
    if (marks.isEmpty) return null;
    var style = const TextStyle();
    if (marks.contains(TextMarkType.bold)) style = AppText.weighted(style, FontWeight.w800);
    if (marks.contains(TextMarkType.italic)) style = style.copyWith(fontStyle: FontStyle.italic);
    if (marks.contains(TextMarkType.underline)) {
      style = style.copyWith(decoration: TextDecoration.underline, decorationColor: ink);
    }
    if (marks.contains(TextMarkType.highlight)) style = style.copyWith(backgroundColor: highlight);
    return style;
  }
}
