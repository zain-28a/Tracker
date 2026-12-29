import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../domain/notes/styled_text.dart';
import '../paper/paper_look.dart';
import 'sheet_lines.dart';

/// The text of one line of a note, a paragraph or an item of a checklist, as
/// its field holds it.
///
/// The field begins with an invisible character. A keyboard on a screen says
/// nothing when Backspace is pressed at the start of a field, but it does
/// remove this character, and that is how the line knows to join the one above.
class LineTextController extends TextEditingController {
  /// Creates the controller holding [styled].
  LineTextController(this._styled) : super.fromValue(_valueOf(_styled, _styled.length));

  /// The invisible first character.
  static const String mark = '\u200B';

  StyledText _styled;

  /// The colours to draw in; set by the field.
  PaperLook look = PaperLook.dark;

  /// The text and its marks.
  StyledText get styled => _styled;

  /// The place of the caret in [styled], or `null` when it is nowhere.
  int? get caret => selection.isValid ? _inText(selection.extentOffset) : null;

  /// Where the selection was begun, in [styled].
  int get anchor => selection.isValid ? _inText(selection.baseOffset) : _styled.length;

  /// The chosen part of [styled].
  (int, int) get range => selection.isValid
      ? (_inText(selection.start), _inText(selection.end))
      : (_styled.length, _styled.length);

  int _inText(int offset) => (offset - 1).clamp(0, _styled.length);

  static TextEditingValue _valueOf(StyledText styled, int caret) => TextEditingValue(
    text: '$mark${styled.text}',
    selection: TextSelection.collapsed(offset: caret.clamp(0, styled.length) + 1),
  );

  /// Shows [styled]. With [caret] the cursor goes there, otherwise it stays
  /// as near as it can.
  void show(StyledText styled, {int? caret}) {
    if (styled == _styled && caret == null && text == '$mark${styled.text}') return;
    _styled = styled;
    final next = _valueOf(styled, caret ?? this.caret ?? styled.length);
    if (next.text == value.text && caret == null) {
      // Only the marks changed; keep the selection, and what is being composed.
      notifyListeners();
    } else {
      value = next;
    }
  }

  /// Chooses the part from [start] to [end].
  void select(int start, int end) =>
      selection = TextSelection(baseOffset: start + 1, extentOffset: end + 1);

  /// Takes over what the field was changed to. The caller has made [styled] of
  /// it.
  void accept(StyledText styled) => _styled = styled;

  @override
  set value(TextEditingValue newValue) {
    // The caret never goes before the invisible character.
    final selection = newValue.selection;
    if (newValue.text.startsWith(mark) &&
        selection.isValid &&
        (selection.baseOffset == 0 || selection.extentOffset == 0)) {
      newValue = newValue.copyWith(
        selection: selection.copyWith(
          baseOffset: selection.baseOffset < 1 ? 1 : selection.baseOffset,
          extentOffset: selection.extentOffset < 1 ? 1 : selection.extentOffset,
        ),
      );
    }
    super.value = newValue;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final base = style ?? const TextStyle();
    if (text != '$mark${_styled.text}') return TextSpan(style: base, text: text);
    final composing = withComposing && value.isComposingRangeValid && !value.composing.isCollapsed
        ? value.composing
        : null;
    return TextSpan(
      style: base,
      children: <InlineSpan>[
        const TextSpan(text: mark),
        ...look.spansOf(
          _styled,
          base,
          underlined: composing == null ? null : (composing.start - 1, composing.end - 1),
        ),
      ],
    );
  }
}

/// One line on screen: its text and its focus.
class NoteLine {
  /// Creates the line [id] holding [text].
  NoteLine(this.id, StyledText text)
    : controller = LineTextController(text),
      focus = FocusNode(debugLabel: 'note line $id');

  /// The id of the paragraph or of the checklist item, or [title].
  final String id;

  /// The id of the title's line.
  static const String title = 'title';

  /// Holds the text.
  final LineTextController controller;

  /// Holds the focus.
  final FocusNode focus;

  /// The text as it is laid out, when its field is on screen or close by.
  RenderEditable? get render {
    final field = focus.context?.findAncestorStateOfType<EditableTextState>();
    if (field == null) return null;
    final render = field.renderEditable;
    return RenderMeasured.isInList(render) ? render : null;
  }

  /// Lets go of both.
  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}
