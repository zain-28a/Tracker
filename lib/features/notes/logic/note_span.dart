part of 'note_editor_controller.dart';

/// A selection that reaches over lines of a note: from where it was begun to
/// where it was drawn.
@immutable
class NoteSpan {
  /// Creates a span.
  const NoteSpan(this.base, this.extent);

  /// Where it began.
  final LinePlace base;

  /// Where it was drawn to, above or below [base].
  final LinePlace extent;

  @override
  bool operator ==(Object other) =>
      other is NoteSpan && other.base == base && other.extent == extent;

  @override
  int get hashCode => Object.hash(base, extent);
}

/// What was last copied out of a note, with its styles. The device's clipboard
/// has the words; pasting looks here when they are the same.
abstract final class NoteClipboard {
  static String _text = '';
  static List<NoteLineRow> _rows = const <NoteLineRow>[];

  /// Keeps [rows] and returns their words.
  static String keep(List<NoteLineRow> rows) {
    _rows = rows;
    return _text = NoteLines.plainText(rows);
  }

  /// The rows whose words are [text], or `null`.
  static List<NoteLineRow>? rowsOf(String text) => text == _text && _rows.isNotEmpty ? _rows : null;
}

/// Working on several lines at once.
extension NoteSpanEditing on NoteEditorController {
  /// The ends of the span from the top, or `null` when there is none.
  (LinePlace, LinePlace)? get _ends {
    final span = _span.value;
    if (span == null) return null;
    final ids = lineIds;
    final base = ids.indexOf(span.base.line), extent = ids.indexOf(span.extent.line);
    if (base < 0 || extent < 0) return null;
    final isDown = base < extent || base == extent && span.base.offset <= span.extent.offset;
    return isDown ? (span.base, span.extent) : (span.extent, span.base);
  }

  /// The first and the last place of the span.
  (LinePlace, LinePlace)? get spanEnds => _ends;

  /// Selects from [base] to [extent].
  void select(LinePlace base, LinePlace extent) {
    final next = NoteSpan(base, extent);
    if (next == _span.value) return;
    choosePicture(null, keepsFocus: true);
    _span.value = next;
    _caret.beat();
  }

  /// Selects all of the text, and the title when it has the caret.
  void selectEverything() {
    final ids = lineIds;
    final first = currentLine == NoteLine.title || ids.length < 2 ? ids.first : ids[1];
    select((line: first, offset: 0), (line: ids.last, offset: _placeOf(ids.last)!.text.length));
    _holdKeyboard();
  }

  /// Ends the selection. With [caretAt] the caret goes to its end or its start.
  void clearSpan({bool? caretAtEnd}) {
    final ends = _ends;
    if (_span.value == null) return;
    _span.value = null;
    _caret.beat();
    if (caretAtEnd == null || ends == null) return;
    final to = caretAtEnd ? ends.$2 : ends.$1;
    focus(to.line, to.offset);
  }

  /// Makes sure that a field listens to the keyboard for the span: that of the
  /// line it was drawn to when it is on screen, else the one that did before.
  void _holdKeyboard() {
    final span = _span.value;
    if (span == null) return;
    final extent = line(span.extent.line);
    final holder = extent.focus.context != null ? extent : _lines[_current];
    if (holder == null) return;
    final at = holder == extent ? span.extent.offset : holder.controller.caret ?? 0;
    holder.controller.show(holder.controller.styled, caret: at);
    _current = holder.id;
    if (!holder.focus.hasFocus) holder.focus.requestFocus();
  }

  /// Settles the selection once the hand has let go of it.
  void finishSelecting() {
    _holdKeyboard();
    _caret.beat();
  }

  /// The part of the line [id] in the span, or `null`.
  (int, int)? spanIn(String id) {
    final ends = _ends;
    if (ends == null) return null;
    final (start, end) = ends;
    final ids = lineIds;
    final at = ids.indexOf(id);
    if (at < ids.indexOf(start.line) || at > ids.indexOf(end.line)) return null;
    return (
      id == start.line ? start.offset : 0,
      id == end.line ? end.offset : _placeOf(id)!.text.length,
    );
  }

  /// The pictures and drawings between the ends of the span.
  Set<String> get blocksInSpan {
    final ends = _ends;
    if (ends == null) return const <String>{};
    return <String>{for (final row in _rowsIn(ends).whereType<NoteOtherRow>()) row.id};
  }

  NoteLines get _rows => NoteLines(<NoteLineRow>[
    NoteTextLine(NoteLine.title, LineKind.paragraph, _title),
    ...NoteLines.of(_documentWithInk).rows,
  ]);

  /// The blocks with the drawings as they are now, for copying.
  NoteDocument get _documentWithInk => NoteDocument(<NoteBlock>[
    for (final block in _document.blocks)
      block is InkBlock ? InkBlock(block.id, _pads[block.id]?.drawing ?? block.drawing) : block,
  ]);

  List<NoteLineRow> _rowsIn((LinePlace, LinePlace) ends) => _rows.between(ends.$1, ends.$2);

  /// Takes over [rows], of which the first is the title.
  void _takeRows(NoteLines rows) {
    final title = rows.rows.first as NoteTextLine;
    _title = StyledText(title.text.text);
    // The drawings in the document stay as they were opened: their pads know
    // better, and undo finds them again.
    final before = <String, NoteBlock>{for (final block in _document.blocks) block.id: block};
    final document = NoteLines(rows.rows.sublist(1)).toDocument(_app.ids.newId);
    _document = NoteDocument(<NoteBlock>[
      for (final block in document.blocks)
        block is InkBlock && before[block.id] is InkBlock ? before[block.id]! : block,
      if (document.blocks.isEmpty) TextBlock(_app.ids.newId()),
    ]);
  }

  /// Takes the selected text out. Returns where the caret belongs, or `null`
  /// when nothing was selected.
  LinePlace? _takeOutSpan() {
    final ends = _ends;
    if (ends == null) return null;
    final (start, end) = ends;
    var rows = _rows;
    if (start.line == NoteLine.title && end.line != NoteLine.title) {
      // What is left of the last line stays in the text.
      final last = rows.indexOf(end.line);
      final rest = rows.rows[last] as NoteTextLine;
      rows = NoteLines(<NoteLineRow>[
        (rows.rows.first as NoteTextLine).copyWith(text: _title.slice(0, start.offset)),
        if (end.offset < rest.text.length) rest.copyWith(text: rest.text.slice(end.offset)),
        ...rows.rows.skip(last + 1),
      ]);
    } else {
      rows = rows.without(start, end);
    }
    _span.value = null;
    _takeRows(rows);
    return start;
  }

  /// Deletes what is selected.
  void deleteSpan() {
    if (_ends == null) return;
    _record();
    final at = _takeOutSpan()!;
    _changed();
    focus(at.line, at.offset);
  }

  /// Copies what is selected and returns its words, for the device's clipboard.
  String copySpan() {
    final ends = _ends;
    return ends == null ? '' : NoteClipboard.keep(_rowsIn(ends));
  }

  /// Puts [text] in the place of what is selected, or at the caret. When it was
  /// copied from a note its styles come along.
  void pasteText(String text) {
    final clean = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final id = currentLine;
    if (clean.isEmpty || _span.value == null && id == null) return;
    _record();
    var at = _takeOutSpan();
    if (at == null) {
      final (start, end) = line(id!).controller.range;
      if (start != end) {
        _takeRows(_rows.without((line: id, offset: start), (line: id, offset: end)));
      }
      at = (line: id, offset: start);
    }
    _putIn(at, clean);
  }

  /// Puts [text] in at [at]. The step for undo was taken before.
  void _putIn(LinePlace at, String text) {
    final copied = NoteClipboard.rowsOf(text);
    if (at.line == NoteLine.title) {
      final flat = text.replaceAll('\n', ' ');
      _title = StyledText(_title.insert(at.offset, flat).text);
      _changed();
      return focus(NoteLine.title, at.offset + flat.length);
    }
    final rows = _rows;
    final here = rows.rows[rows.indexOf(at.line)] as NoteTextLine;
    final added = copied == null
        ? <NoteLineRow>[
            for (final part in text.split('\n'))
              NoteTextLine(_app.ids.newId(), here.kind, StyledText(part), list: here.list),
          ]
        : <NoteLineRow>[
            for (final row in copied)
              switch (row) {
                NoteTextLine() => row.copyWith(id: _app.ids.newId()),
                NoteOtherRow(:final ImageBlock block) => NoteOtherRow(
                  ImageBlock(
                    _app.ids.newId(),
                    imageId: block.imageId,
                    width: block.width,
                    height: block.height,
                    caption: block.caption,
                    share: block.share,
                  ),
                ),
                NoteOtherRow(:final InkBlock block) => NoteOtherRow(
                  InkBlock(_app.ids.newId(), block.drawing),
                ),
                NoteOtherRow() => row,
              },
          ];
    final (next, end) = rows.inserting(at, added, _app.ids.newId);
    _takeRows(next);
    _changed();
    focus(end.line, end.offset);
  }

  /// The field of the line [id] was changed to [plain], with the caret at
  /// [caret], while a selection reached over lines, or by pasting what was
  /// copied from a note. Returns whether that was dealt with here.
  bool _typedOver(_Place place, String plain, int caret) {
    final old = place.text.text;
    if (_span.value != null) {
      final length = plain.length - old.length;
      final isInsert =
          length > 0 &&
          caret >= length &&
          plain.substring(0, caret - length) + plain.substring(caret) == old;
      // Anything else is a Backspace.
      final typed = isInsert ? plain.substring(caret - length, caret) : '';
      _record();
      final at = _takeOutSpan();
      if (at == null) return false;
      if (typed.isNotEmpty) {
        _putIn(at, typed);
      } else {
        _changed();
        focus(at.line, at.offset);
      }
      return true;
    }
    if (plain.length < 2 || place.itemId == null && place.blockId == NoteLine.title) return false;
    final copied = NoteClipboard._text;
    final from = caret - copied.length;
    if (copied.length < 2 || from < 0 || plain.substring(from, caret) != copied) return false;
    final before = plain.substring(0, from), after = plain.substring(caret);
    if (before.length + after.length > old.length ||
        !old.startsWith(before) ||
        !old.endsWith(after)) {
      return false;
    }
    _record();
    final line = place.itemId ?? place.blockId;
    if (before.length + after.length < old.length) {
      _takeRows(
        _rows.without(
          (line: line, offset: before.length),
          (line: line, offset: old.length - after.length),
        ),
      );
    }
    _putIn((line: line, offset: before.length), copied);
    return true;
  }

  /// The lines of text in the span; without the title, which has one style.
  Set<String> get _spanLines {
    final ends = _ends;
    if (ends == null) return const <String>{};
    return <String>{
      for (final row in _rowsIn(ends).whereType<NoteTextLine>())
        if (row.id != NoteLine.title) row.id,
    };
  }

  /// The marks all of the selected text has.
  Set<TextMarkType> get _spanMarks {
    final parts = <StyledText>[
      for (final row in _rowsIn(_ends!).whereType<NoteTextLine>())
        if (row.id != NoteLine.title && !row.text.isEmpty) row.text,
    ];
    if (parts.isEmpty) return const <TextMarkType>{};
    return <TextMarkType>{
      for (final type in TextMarkType.values)
        if (parts.every((text) => text.covers(type, 0, text.length))) type,
    };
  }

  void _toggleSpanMark(TextMarkType type) {
    final lines = _spanLines;
    if (lines.isEmpty) return;
    final takesOff = _spanMarks.contains(type);
    _record();
    final parts = <String, (int, int)>{for (final id in lines) id: spanIn(id)!};
    _takeRows(
      _rows.changing(lines, (line) {
        final (start, end) = parts[line.id]!;
        return line.copyWith(
          text: takesOff ? line.text.unmark(type, start, end) : line.text.mark(type, start, end),
        );
      }),
    );
    _changed();
    _caret.beat();
  }

  /// The kind all selected lines are of, or `null`.
  LineKind? get _spanKind {
    final kinds = <LineKind>{
      for (final row in _rowsIn(_ends!).whereType<NoteTextLine>())
        if (row.id != NoteLine.title) row.kind,
    };
    return kinds.length == 1 ? kinds.single : null;
  }

  void _toggleSpanKind(LineKind kind) {
    final lines = _spanLines;
    if (lines.isEmpty) return;
    final next = _spanKind == kind ? LineKind.paragraph : kind;
    _record();
    _takeRows(_rows.changing(lines, (line) => line.copyWith(kind: next)));
    _changed();
    _caret.beat();
  }
}
