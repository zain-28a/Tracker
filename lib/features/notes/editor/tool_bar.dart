import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/styled_text.dart';
import '../../../ui/controls/controls.dart';
import '../../../ui/glass/glass.dart';
import '../../../ui/ink/ink.dart';
import '../../trackers/editor/widgets/reveal.dart';
import '../../trackers/editor/widgets/select_mark.dart';
import '../logic/ink_clipboard.dart';
import '../logic/note_editor_controller.dart';
import '../logic/pen_tools.dart';
import '../paper/paper_look.dart';
import 'tool_icons.dart';

/// The glass bar at the foot of an open note: how the text looks while the
/// keyboard is in use, the pens while drawing. At its end stands the way from
/// one to the other. Left to right in every language.
class NoteToolBar extends StatelessWidget {
  /// Creates the bar for [note].
  const NoteToolBar({
    super.key,
    required this.note,
    required this.contentUnderneath,
    required this.onDraw,
    required this.onType,
    required this.onMakeTask,
    required this.onPasteInk,
    required this.onAddPictures,
  });

  /// The open note.
  final NoteEditorController note;

  /// Whether the note lies under the bar.
  final bool contentUnderneath;

  /// Takes up the pen.
  final VoidCallback onDraw;

  /// Goes back to the keyboard.
  final VoidCallback onType;

  /// Makes a task of the line with the caret.
  final VoidCallback onMakeTask;

  /// Lets the user choose pictures to put into the note.
  final VoidCallback onAddPictures;

  /// Pastes ink where the user is looking.
  final VoidCallback onPasteInk;

  /// The height of one row of the bar.
  static const double rowHeight = 56;

  static const double _radius = 28;

  @override
  Widget build(BuildContext context) => GeometryLtr(
    child: GlassSurface(
      shape: const GlassRoundedShape(radius: _radius),
      // Dense enough for white signs over a white sheet.
      material: GlassMaterial.toast.solidified(note.page.isLight ? 0.72 : 0.4),
      contentUnderneath: contentUnderneath,
      shadow: true,
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[
          note,
          note.caret,
          note.tools,
          note.chosenInk,
          note.chosenPicture,
        ]),
        builder: (context, _) => note.tools.isDrawing ? _pens(context) : _text(context),
      ),
    ),
  );

  // Text.

  Widget _text(BuildContext context) {
    final l10n = context.l10n;
    final block = note.currentBlock;
    final style = block is TextBlock ? block.style : null;
    final marks = note.activeMarks;
    final picture = note.chosenPicture.value;
    Widget act(IconData icon, String label, VoidCallback? onPressed) => BarButton(
      width: 52,
      icon: Icon(
        icon,
        size: 22,
        color: AppColors.ink.withValues(alpha: onPressed == null ? 0.35 : 1),
      ),
      label: label,
      onPressed: onPressed,
    );
    VoidCallback? move({required bool up}) =>
        note.canMovePicture(picture!, up: up) ? () => note.movePicture(picture, up: up) : null;
    Widget mark(TextMarkType type, IconData icon, String label) => BarButton(
      icon: Icon(icon, size: 21, color: AppColors.ink),
      label: label,
      selected: marks.contains(type),
      onPressed: () => note.toggleMark(type),
    );
    Widget line(TextBlockStyle type, IconData icon, String label) => BarButton(
      icon: Icon(icon, size: 21, color: AppColors.ink),
      label: label,
      selected: style == type,
      onPressed: () => note.toggleStyle(type),
    );
    return SizedBox(
      height: rowHeight,
      child: Row(
        children: <Widget>[
          Expanded(
            child: picture != null
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: <Widget>[
                      act(Icons.arrow_upward_rounded, l10n.notesPictureUp, move(up: true)),
                      act(Icons.arrow_downward_rounded, l10n.notesPictureDown, move(up: false)),
                      act(
                        Icons.delete_outline_rounded,
                        l10n.actionDelete,
                        () => note.removePicture(picture),
                      ),
                    ],
                  )
                : _Sideways(
                    children: <Widget>[
                      BarButton(
                        icon: const Icon(Icons.checklist_rounded, size: 21, color: AppColors.ink),
                        label: l10n.notesChecklist,
                        selected: block is ChecklistBlock,
                        onPressed: note.toggleChecklist,
                      ),
                      line(TextBlockStyle.heading, Icons.title_rounded, l10n.notesHeading),
                      mark(TextMarkType.bold, Icons.format_bold_rounded, l10n.notesBold),
                      BarButton(
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 21,
                          color: AppColors.ink,
                        ),
                        label: l10n.notesPictureInsert,
                        onPressed: onAddPictures,
                      ),
                      mark(TextMarkType.highlight, Icons.border_color_rounded, l10n.notesHighlight),
                      line(
                        TextBlockStyle.bullet,
                        Icons.format_list_bulleted_rounded,
                        l10n.notesBullets,
                      ),
                      line(
                        TextBlockStyle.numbered,
                        Icons.format_list_numbered_rounded,
                        l10n.notesNumbers,
                      ),
                      mark(TextMarkType.italic, Icons.format_italic_rounded, l10n.notesItalic),
                      mark(
                        TextMarkType.underline,
                        Icons.format_underlined_rounded,
                        l10n.notesUnderline,
                      ),
                      BarButton(
                        icon: const Icon(Icons.add_task_rounded, size: 21, color: AppColors.ink),
                        label: l10n.notesMakeTask,
                        onPressed: onMakeTask,
                      ),
                    ],
                  ),
          ),
          const _Divider(),
          Padding(
            padding: const EdgeInsets.only(left: 2, right: 7),
            child: IconCircleButton(
              tone: CircleTone.white,
              diameter: 42,
              icon: const ToolIcon(InkTool.pen, body: AppColors.onWhite, size: 23),
              semanticLabel: l10n.notesDraw,
              onPressed: onDraw,
            ),
          ),
        ],
      ),
    );
  }

  // Pens.

  Widget _pens(BuildContext context) {
    final l10n = context.l10n;
    final tools = note.tools;
    final tone = PaperLook.of(note.page).tone;
    Widget tool(InkTool tool, String label) {
      final color = tools.colorOf(tool);
      return BarButton(
        width: 48,
        icon: ToolIcon(tool, color: color == null ? null : _seen(tool, color, tone)),
        label: label,
        selected: tools.tool == tool,
        onPressed: () => tools.tool = tool,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Reveal(
          child: tools.tool == InkTool.lasso
              ? _InkActions(note: note, tone: tone, onPaste: onPasteInk)
              : _PenChoices(tools: tools, tone: tone),
        ),
        SizedBox(
          height: rowHeight - 4,
          child: Row(
            children: <Widget>[
              const SizedBox(width: 6),
              tool(InkTool.pen, l10n.notesPen),
              tool(InkTool.highlighter, l10n.notesHighlighter),
              tool(InkTool.eraser, l10n.notesEraser),
              tool(InkTool.lasso, l10n.notesLasso),
              const Spacer(),
              BarButton(
                width: 48,
                icon: Icon(
                  tools.fingerScrolls ? Icons.do_not_touch_outlined : Icons.touch_app_outlined,
                  size: 21,
                  color: AppColors.ink,
                ),
                label: l10n.notesFingerDraws,
                selected: !tools.fingerScrolls,
                onPressed: () => tools.fingerScrolls = !tools.fingerScrolls,
              ),
              const _Divider(),
              Padding(
                padding: const EdgeInsets.only(left: 2, right: 7),
                child: IconCircleButton(
                  tone: CircleTone.white,
                  diameter: 42,
                  icon: const Icon(Icons.keyboard_alt_outlined, size: 22, color: AppColors.onWhite),
                  semanticLabel: l10n.notesType,
                  onPressed: onType,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

/// A pen's colour as it will be seen, made for a dark bar: what is black on
/// paper is shown white here.
Color _seen(InkTool tool, int color, InkTone tone) {
  if (tool == InkTool.highlighter || tone == InkTone.dark) return Color(color);
  final seen = InkStyle.penOn(color, tone);
  return seen.computeLuminance() < 0.03 ? AppColors.ink : Color(color);
}

/// The widths and colours of the tool in hand; for the eraser its widths and
/// what it takes.
class _PenChoices extends StatelessWidget {
  const _PenChoices({required this.tools, required this.tone});

  final PenTools tools;
  final InkTone tone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final widths = tools.widths;
    final names = <String>[l10n.notesThin, l10n.notesMedium, l10n.notesThick];
    return Container(
      height: 50,
      margin: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Row(
        children: <Widget>[
          for (final (i, width) in widths.indexed)
            _Choice(
              label: names[i],
              selected: tools.width == width,
              onPressed: () => tools.width = width,
              child: SizedBox.square(
                dimension: const <double>[5, 9, 14][i],
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
                ),
              ),
            ),
          const _Divider(),
          if (tools.tool == InkTool.eraser)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: ReadingDirection(
                  child: SegmentedControl<bool>(
                    segments: <Segment<bool>>[
                      Segment<bool>(value: false, label: l10n.notesEraseParts),
                      Segment<bool>(value: true, label: l10n.notesEraseStrokes),
                    ],
                    selected: tools.erasesStrokes,
                    onChanged: (value) => tools.erasesStrokes = value,
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  for (final (i, color) in tools.palette.indexed)
                    Flexible(
                      child: _Choice(
                        label: l10n.notesInkColor('${i + 1}'),
                        selected: tools.color == color,
                        rings: true,
                        onPressed: () => tools.color = color,
                        child: _Dot(color: _seen(tools.tool, color, tone)),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// What can be done with the ink that the lasso has chosen. Before that, how to
/// choose, and the way to paste.
class _InkActions extends StatelessWidget {
  const _InkActions({required this.note, required this.tone, required this.onPaste});

  final NoteEditorController note;
  final InkTone tone;
  final VoidCallback onPaste;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ink = note.chosenInk.value;
    Widget action(IconData icon, String label, VoidCallback act) => BarButton(
      width: 40,
      icon: Icon(icon, size: 20, color: AppColors.ink),
      label: label,
      onPressed: act,
    );
    return Container(
      height: 50,
      margin: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: ink == null
          ? ValueListenableBuilder<List<InkStroke>?>(
              valueListenable: InkClipboard.strokes,
              builder: (context, copied, _) => Row(
                children: <Widget>[
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      child: ReadingDirection(
                        child: Text(
                          l10n.notesLassoHint,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: AppText.caption.copyWith(color: AppColors.muted),
                        ),
                      ),
                    ),
                  ),
                  if (copied != null) ...<Widget>[
                    const _Divider(),
                    action(Icons.content_paste_rounded, l10n.notesPaste, onPaste),
                  ],
                ],
              ),
            )
          : Row(
              children: <Widget>[
                action(Icons.content_copy_rounded, l10n.notesCopy, note.copyInk),
                action(Icons.content_cut_rounded, l10n.notesCut, note.cutInk),
                action(Icons.delete_outline_rounded, l10n.actionDelete, note.deleteInk),
                const _Divider(),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: <Widget>[
                      for (final (i, color) in note.tools.palette.indexed)
                        Flexible(
                          child: _Choice(
                            label: l10n.notesInkColor('${i + 1}'),
                            selected: ink.selectedStrokes.every((stroke) => stroke.color == color),
                            rings: true,
                            onPressed: () => ink.recolorSelection(color),
                            child: _Dot(color: _seen(InkTool.pen, color, tone)),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// A spot of one colour.
class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 19,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onPressed,
    required this.child,
    this.rings = false,
  });

  final String label;
  final bool selected;
  final bool rings;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: selected,
    semanticLabel: label,
    excludeSemantics: true,
    pressedScale: 0.88,
    borderRadius: AppRadii.pillBorder,
    child: SizedBox(
      width: 34,
      height: AppSizes.minTouch,
      child: SelectMark(
        selected: selected,
        builder: (context, t) => Center(
          child: Container(
            width: 29,
            height: 29,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: rings ? null : AppColors.ink.withValues(alpha: 0.16 * t),
              border: rings
                  ? Border.all(color: AppColors.ink.withValues(alpha: 0.95 * t), width: 1.8)
                  : null,
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// A sign on the bar that stays lit while what it stands for is on.
class BarButton extends StatelessWidget {
  /// Creates the button.
  const BarButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected,
    this.width = 43,
  });

  /// The sign.
  final Widget icon;

  /// Names it for assistive technology.
  final String label;

  /// Acts.
  final VoidCallback? onPressed;

  /// Whether it is on; `null` for a button that only acts.
  final bool? selected;

  /// The room it takes.
  final double width;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: selected,
    feedback: FeedbackToken.selection,
    semanticLabel: label,
    excludeSemantics: true,
    pressedScale: 0.9,
    borderRadius: AppRadii.pillBorder,
    child: SizedBox(
      width: width,
      height: AppSizes.minTouch,
      child: Center(
        child: SelectMark(
          selected: selected ?? false,
          builder: (context, t) => Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.ink.withValues(alpha: 0.17 * t),
              borderRadius: BorderRadius.circular(13),
            ),
            child: icon,
          ),
        ),
      ),
    ),
  );
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 24,
    margin: const EdgeInsets.symmetric(horizontal: 5),
    color: AppColors.ink.withValues(alpha: 0.14),
  );
}

/// Signs in a row that scrolls sideways where there are too many, with its
/// end melting away to say so.
class _Sideways extends StatelessWidget {
  const _Sideways({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (rect) => const LinearGradient(
      colors: <Color>[Color(0x00000000), Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
      stops: <double>[0, 0.03, 0.9, 1],
    ).createShader(rect),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      primary: false,
      padding: const EdgeInsets.only(left: 8, right: 20),
      child: Row(children: children),
    ),
  );
}
