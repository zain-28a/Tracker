import 'package:flutter/widgets.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/notes/note_page.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/sheets/app_sheet.dart';
import '../../trackers/editor/widgets/select_mark.dart';
import '../logic/note_editor_controller.dart';
import '../paper/sheet_paint.dart';

/// Opens the choice of paper for the open [note]. The note behind the sheet
/// follows every choice at once.
Future<void> showPageSheet(BuildContext context, NoteEditorController note) => showAppSheet<void>(
  context,
  title: context.l10n.notesPaper,
  barrierLabel: context.l10n.actionClose,
  builder: (_) => ListenableBuilder(
    listenable: note,
    builder: (context, _) => _PaperChoices(note: note),
  ),
);

class _PaperChoices extends StatelessWidget {
  const _PaperChoices({required this.note});

  final NoteEditorController note;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final page = note.page;
    String name(NoteTemplate template) => switch (template) {
      NoteTemplate.blank => l10n.notesPaperBlank,
      NoteTemplate.ruled => l10n.notesPaperRuled,
      NoteTemplate.grid => l10n.notesPaperGrid,
      NoteTemplate.dotted => l10n.notesPaperDotted,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SegmentedControl<NotePaper>(
          segments: <Segment<NotePaper>>[
            Segment<NotePaper>(value: NotePaper.dark, label: l10n.notesPaperDark),
            Segment<NotePaper>(value: NotePaper.light, label: l10n.notesPaperLight),
          ],
          selected: page.paper,
          onChanged: (paper) => note.page = page.copyWith(paper: paper),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: <Widget>[
            for (final (i, template) in NoteTemplate.values.indexed) ...<Widget>[
              if (i > 0) const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _Sample(
                  page: page.copyWith(template: template),
                  name: name(template),
                  selected: page.template == template,
                  onPressed: () => note.page = page.copyWith(template: template),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

class _Sample extends StatelessWidget {
  const _Sample({
    required this.page,
    required this.name,
    required this.selected,
    required this.onPressed,
  });

  final NotePage page;
  final String name;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: selected,
    semanticLabel: name,
    excludeSemantics: true,
    borderRadius: AppRadii.fieldBorder,
    child: Column(
      children: <Widget>[
        SelectMark(
          selected: selected,
          builder: (context, t) => Container(
            height: 92,
            foregroundDecoration: BoxDecoration(
              borderRadius: AppRadii.fieldBorder,
              border: Border.all(
                color: Color.lerp(AppColors.raisedRim, AppColors.ink, t)!,
                width: 1 + t,
              ),
            ),
            child: ClipRRect(
              borderRadius: AppRadii.fieldBorder,
              // A corner of the sheet at its real size rather than all of it.
              child: OverflowBox(
                alignment: Alignment.topLeft,
                maxWidth: 240,
                minWidth: 240,
                child: CustomPaint(painter: SheetPainter(page), size: Size.infinite),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.caption.copyWith(color: selected ? AppColors.ink : AppColors.muted),
        ),
      ],
    ),
  );
}
