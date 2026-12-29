import 'dart:async';

import 'package:flutter/material.dart'
    show
        AdaptiveTextSelectionToolbar,
        InputBorder,
        InputDecoration,
        Material,
        MaterialType,
        TextField,
        TextSelectionTheme,
        TextSelectionThemeData;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/note_lines.dart';
import '../../../domain/notes/styled_text.dart';
import '../../trackers/editor/widgets/select_mark.dart';
import '../logic/line_controller.dart';
import '../logic/note_editor_controller.dart';
import '../paper/line_mark.dart';
import '../paper/paper_look.dart';
import '../paper/sheet_layout.dart';
import '../paper/sheet_paint.dart';

/// One line of an open note: its mark and its text, which can be typed in.
/// Each line runs in the direction of its own words.
class NoteLineField extends StatelessWidget {
  /// Creates the field for the line [id].
  const NoteLineField({
    super.key,
    required this.note,
    required this.id,
    required this.step,
    this.block,
    this.item,
    this.hint,
    this.autofocus = false,
  });

  /// The open note.
  final NoteEditorController note;

  /// The line's id.
  final String id;

  /// Its block, or `null` for the title.
  final NoteBlock? block;

  /// Its item, on a checklist.
  final ChecklistItem? item;

  /// The distance of the printed lines in pixels, or `null`.
  final double? step;

  /// Shown while it is empty.
  final String? hint;

  /// Whether it takes the focus when it appears.
  final bool autofocus;

  /// The space at both sides of the text.
  static const double margin = SheetMeasures.margin;

  /// The room of a mark before the text.
  static const double markWidth = SheetMeasures.markWidth;

  @override
  Widget build(BuildContext context) {
    final look = PaperLook.of(note.page);
    final line = note.line(id);
    line.controller.look = look;
    final block = this.block, item = this.item;
    final natural = switch (block) {
      null => look.title,
      final TextBlock block => look.text(block.style),
      _ => look.text(TextBlockStyle.paragraph),
    };
    final style = PaperLook.onLines(
      item?.isDone ?? false ? natural.copyWith(color: look.soft) : natural,
      step,
    );
    final mark = block == null ? null : LineMark.of(note.document, block, item);
    final reading = readingDirectionOf(context);
    // On blank paper lines get a little air; on printed lines they sit on them.
    final gap = step != null ? 0.0 : SheetMeasures.gapOf(block is TextBlock ? block.style : null);
    return WholeLines(
      step: step,
      child: ListenableBuilder(
        listenable: line.controller,
        // The same field throughout, so that it keeps its state.
        child: _field(context, line, style, look),
        builder: (context, field) {
          final text = line.controller.styled.text;
          final direction = text.trim().isEmpty ? reading : directionOfText(text);
          return Directionality(
            textDirection: direction,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: margin, vertical: gap),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (mark != null) _mark(context, mark, style, look),
                  Expanded(child: field!),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _mark(BuildContext context, LineMark mark, TextStyle style, PaperLook look) {
    final height = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    if (mark is! BoxMark) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 6),
        child: SizedBox(width: markWidth - 6, height: height, child: mark.build(look)),
      );
    }
    return Pressable(
      onPressed: () => note.toggleItem(block!.id, item!.id),
      feedback: mark.isDone ? FeedbackToken.toggleOff : FeedbackToken.toggleOn,
      pressedScale: 0.84,
      selected: mark.isDone,
      semanticLabel: context.l10n.notesTick(item!.text.text),
      excludeSemantics: true,
      borderRadius: AppRadii.tileInnerBorder,
      child: SizedBox(
        width: SheetMeasures.boxWidth,
        height: height,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: SelectMark(
            selected: mark.isDone,
            builder: (_, t) => SizedBox(
              width: 20,
              child: TickBox(t: t, look: look),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(BuildContext context, NoteLine line, TextStyle style, PaperLook look) {
    final l10n = context.l10n;
    final writes = !note.tools.isDrawing;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, event) => _handleKey(context, line, event),
      child: TextSelectionTheme(
        data: TextSelectionThemeData(
          cursorColor: look.ink,
          selectionColor: look.ink.withValues(alpha: 0.22),
          selectionHandleColor: look.ink,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Semantics(
            label: block == null ? l10n.notesTitle : l10n.notesText,
            child: ListenableBuilder(
              listenable: Listenable.merge(<Listenable>[line.controller, _SpanFlag.of(note)]),
              builder: (context, _) => Stack(
                children: <Widget>[
                  if (hint != null && line.controller.styled.isEmpty)
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: Text(
                          hint!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style.copyWith(color: look.faint),
                        ),
                      ),
                    ),
                  TextField(
                    controller: line.controller,
                    focusNode: line.focus,
                    autofocus: autofocus,
                    enabled: writes,
                    ignorePointers: !writes,
                    onChanged: (text) => note.typed(id, text),
                    style: style,
                    strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
                    textDirection: Directionality.of(context),
                    textAlign: TextAlign.start,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: null,
                    // A stylus draws here; it does not write letters.
                    stylusHandwritingEnabled: false,
                    showCursor: note.span.value == null,
                    contextMenuBuilder: _menu,
                    cursorWidth: 2,
                    cursorRadius: const Radius.circular(1),
                    // Clear of the bars above and below.
                    scrollPadding: const EdgeInsets.fromLTRB(20, 110, 20, 120),
                    scrollPhysics: const NeverScrollableScrollPhysics(),
                    decoration: const InputDecoration.collapsed(
                      hintText: null,
                      border: InputBorder.none,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The system's bar, in which "Select all" means all of the note.
  Widget _menu(BuildContext context, EditableTextState field) {
    // The bar of the selection over lines is there already.
    if (note.span.value != null) return const SizedBox.shrink();
    void all() {
      field.hideToolbar();
      note.selectEverything();
    }

    final items = <ContextMenuButtonItem>[
      for (final item in field.contextMenuButtonItems)
        if (item.type != ContextMenuButtonType.selectAll) item,
    ];
    if (note.lineIds.length < 3) {
      return AdaptiveTextSelectionToolbar.editableText(editableTextState: field);
    }
    final at = items.lastIndexWhere(
      (item) => const <ContextMenuButtonType>{
        ContextMenuButtonType.cut,
        ContextMenuButtonType.copy,
        ContextMenuButtonType.paste,
      }.contains(item.type),
    );
    items.insert(
      at + 1,
      ContextMenuButtonItem(type: ContextMenuButtonType.selectAll, onPressed: all),
    );
    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: field.contextMenuAnchors,
      buttonItems: items,
    );
  }

  /// The keys that lead out of a line or act on the whole note. All others are
  /// the field's own.
  KeyEventResult _handleKey(BuildContext context, NoteLine line, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final key = event.logicalKey;
    KeyEventResult did(void Function() act) {
      act();
      return KeyEventResult.handled;
    }

    if (keys.isControlPressed || keys.isMetaPressed) {
      return switch (key) {
        LogicalKeyboardKey.keyZ => did(keys.isShiftPressed ? note.redo : note.undo),
        LogicalKeyboardKey.keyY => did(note.redo),
        LogicalKeyboardKey.keyB => did(() => note.toggleMark(TextMarkType.bold)),
        LogicalKeyboardKey.keyI => did(() => note.toggleMark(TextMarkType.italic)),
        LogicalKeyboardKey.keyU => did(() => note.toggleMark(TextMarkType.underline)),
        LogicalKeyboardKey.keyA when line.id != NoteLine.title || note.span.value != null => did(
          note.selectEverything,
        ),
        LogicalKeyboardKey.keyC when note.span.value != null => did(_copySpan),
        LogicalKeyboardKey.keyX when note.span.value != null => did(() {
          _copySpan();
          note.deleteSpan();
        }),
        _ => _moveKey(line, key),
      };
    }
    final moved = _moveKey(line, key);
    if (moved == KeyEventResult.handled) return moved;
    if (note.span.value != null) {
      if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
        return did(note.deleteSpan);
      }
      if (key == LogicalKeyboardKey.escape) return did(() => note.clearSpan(caretAtEnd: true));
      return KeyEventResult.ignored;
    }
    if (keys.isShiftPressed || keys.isAltPressed) return KeyEventResult.ignored;
    if (!line.controller.selection.isCollapsed) return KeyEventResult.ignored;
    final above = key == LogicalKeyboardKey.arrowUp, below = key == LogicalKeyboardKey.arrowDown;
    if (!above && !below) return KeyEventResult.ignored;
    if (!_isAtEdge(line, above: above)) return KeyEventResult.ignored;
    return note.focusBeside(id, above: above) ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  void _copySpan() => unawaited(Clipboard.setData(ClipboardData(text: note.copySpan())));

  static final Set<LogicalKeyboardKey> _moves = <LogicalKeyboardKey>{
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.home,
    LogicalKeyboardKey.end,
  };

  /// The arrows, Home and End while a selection reaches over lines, and where
  /// Shift with one of them makes it do so.
  KeyEventResult _moveKey(NoteLine line, LogicalKeyboardKey key) {
    if (!_moves.contains(key)) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final span = note.span.value;
    if (!keys.isShiftPressed) {
      if (span == null) return KeyEventResult.ignored;
      final isLtr = _isLtr(note.line(span.extent.line));
      note.clearSpan(
        caretAtEnd:
            key == LogicalKeyboardKey.arrowDown ||
            key == LogicalKeyboardKey.end ||
            key == (isLtr ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft),
      );
      return KeyEventResult.handled;
    }
    final base = span?.base ?? (line: line.id, offset: line.controller.anchor);
    final from = span?.extent ?? (line: line.id, offset: line.controller.caret ?? 0);
    final to = _moved(from, key, byWord: keys.isControlPressed || keys.isAltPressed);
    if (span == null && (to == null || to.line == line.id)) return KeyEventResult.ignored;
    if (to != null) {
      note
        ..select(base, to)
        ..finishSelecting();
      final field = note.line(to.line).focus.context?.findAncestorStateOfType<EditableTextState>();
      field?.bringIntoView(TextPosition(offset: to.offset + 1));
    }
    return KeyEventResult.handled;
  }

  static bool _isLtr(NoteLine line) =>
      directionOfText(line.controller.styled.text) == TextDirection.ltr;

  /// Where [key] leads from [from], or `null` at the ends of the note.
  LinePlace? _moved(LinePlace from, LogicalKeyboardKey key, {required bool byWord}) {
    final line = note.line(from.line);
    final text = line.controller.styled.text;
    final ids = note.lineIds;
    final index = ids.indexOf(from.line);
    LinePlace? at(int index, int Function(String text) offset) => index < 0 || index >= ids.length
        ? null
        : (line: ids[index], offset: offset(note.line(ids[index]).controller.styled.text));
    if (key == LogicalKeyboardKey.home) return (line: from.line, offset: 0);
    if (key == LogicalKeyboardKey.end) return (line: from.line, offset: text.length);
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowDown) {
      final isUp = key == LogicalKeyboardKey.arrowUp;
      final render = line.render;
      if (render != null) {
        final caret = render.getLocalRectForCaret(TextPosition(offset: from.offset + 1));
        final y = caret.center.dy + (isUp ? -1 : 1) * render.preferredLineHeight;
        if (y > 0 && y < render.size.height) {
          final to = render.getPositionForPoint(render.localToGlobal(Offset(caret.center.dx, y)));
          return (line: from.line, offset: (to.offset - 1).clamp(0, text.length));
        }
        // On in the next line, below or above where it was.
        final next = isUp ? index - 1 : index + 1;
        final beside = next < 0 || next >= ids.length ? null : note.line(ids[next]).render;
        if (beside != null) {
          final x = beside.globalToLocal(render.localToGlobal(caret.center)).dx;
          final to = beside.getPositionForPoint(
            beside.localToGlobal(Offset(x, isUp ? beside.size.height - 2 : 2)),
          );
          return at(next, (text) => (to.offset - 1).clamp(0, text.length));
        }
      }
      return isUp ? at(index - 1, (text) => text.length) : at(index + 1, (_) => 0);
    }
    final isOn = (key == LogicalKeyboardKey.arrowRight) == _isLtr(line);
    if (isOn) {
      if (from.offset >= text.length) return at(index + 1, (_) => 0);
      final rest = text.substring(from.offset);
      final step = byWord
          ? RegExp(r'^\s*\S+').stringMatch(rest)?.length ?? rest.length
          : rest.characters.first.length;
      return (line: from.line, offset: from.offset + step);
    }
    if (from.offset <= 0) return at(index - 1, (text) => text.length);
    final rest = text.substring(0, from.offset);
    final step = byWord
        ? RegExp(r'\S+\s*$').stringMatch(rest)?.length ?? rest.length
        : rest.characters.last.length;
    return (line: from.line, offset: from.offset - step);
  }

  /// Whether the caret is in the first or the last row of the text.
  static bool _isAtEdge(NoteLine line, {required bool above}) {
    final field = line.focus.context?.findAncestorStateOfType<EditableTextState>();
    if (field == null) return false;
    final render = field.renderEditable;
    double topAt(int offset) => render.getLocalRectForCaret(TextPosition(offset: offset)).center.dy;
    final caret = topAt(line.controller.selection.extentOffset);
    final edge = topAt(above ? 0 : line.controller.text.length);
    return (caret - edge).abs() < render.preferredLineHeight / 2;
  }
}

/// Tells the fields when a selection over lines begins or ends, not how it
/// grows.
class _SpanFlag extends ChangeNotifier {
  _SpanFlag(NoteEditorController note) : _had = note.span.value != null {
    note.span.addListener(() {
      final has = note.span.value != null;
      if (has == _had) return;
      _had = has;
      notifyListeners();
    });
  }

  static final Expando<_SpanFlag> _flags = Expando<_SpanFlag>();

  static _SpanFlag of(NoteEditorController note) => _flags[note] ??= _SpanFlag(note);

  bool _had;
}
