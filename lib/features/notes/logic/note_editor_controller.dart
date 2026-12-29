import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' show Offset;

import '../../../app/app_scope.dart';
import '../../../data/services/service_context.dart';
import '../../../domain/models/stored_record.dart';
import '../../../domain/notes/document_editing.dart';
import '../../../domain/notes/note.dart';
import '../../../domain/notes/note_block.dart';
import '../../../domain/notes/note_document.dart';
import '../../../domain/notes/note_lines.dart';
import '../../../domain/notes/note_page.dart';
import '../../../domain/notes/styled_text.dart';
import '../../../ui/ink/ink.dart';
import 'ink_clipboard.dart';
import 'ink_pad.dart';
import 'line_controller.dart';
import 'page_ink.dart';
import 'pen_tools.dart';
import 'sheet_lines.dart';

part 'note_span.dart';

/// Where the text of a line stands in the note.
typedef _Place = ({String blockId, String? itemId, StyledText text});

/// One thing that undo takes back.
sealed class _Step {
  const _Step();
}

/// Everything but the drawings, as it was. The ink over the page is with it
/// because the text takes it along.
class _TextStep extends _Step {
  const _TextStep(this.title, this.document, this.page, this.ink, this.line, this.caret);

  final StyledText title;
  final NoteDocument document;
  final NotePage page;
  final List<InkStroke> ink;
  final String? line;
  final int caret;
}

/// The latest edit of one drawing, which its own history holds.
class _InkStep extends _Step {
  const _InkStep(this.blockId);

  final String blockId;
}

/// An open note: its text, its drawings, one undo over both, and the saving,
/// which happens by itself.
///
/// It tells its listeners when the blocks, the paper, the undo state or what
/// the note is filed under changes. Letters being typed go straight to the
/// field; [caret] tells when what the style buttons show may have changed.
class NoteEditorController extends ChangeNotifier {
  /// Opens [note]. [isStored] is false for a fresh draft.
  NoteEditorController(this._app, Note note, {required bool isStored, this.readPicture})
    : _note = note,
      _stored = isStored,
      _title = StyledText(note.title),
      _document = note.document,
      _page = note.page,
      tools = PenTools(_app.settings.value.notes) {
    if (_document.blocks.isEmpty) {
      _document = NoteDocument(<NoteBlock>[TextBlock(_app.ids.newId())]);
    }
    _list();
    _openInkOver();
    tools.addListener(_applyTools);
    _subscription = _app.repositories.notes.watch(note.id).listen(_follow);
  }

  final AppServices _app;

  /// Finds stored pictures of drawings.
  final PagePictureReader? readPicture;

  /// The pen's tools.
  final PenTools tools;

  /// Where everything on the sheet stands.
  final SheetLines lines = SheetLines();

  /// The ink over the text and the pictures.
  late final PageInk over = PageInk(_note.inkOver, lines);

  Note _note;
  bool _stored;
  bool _gone = false;
  bool _disposed = false;
  StyledText _title;
  NoteDocument _document;
  NotePage _page;
  late final StreamSubscription<Note?> _subscription;

  final Map<String, NoteLine> _lines = <String, NoteLine>{};
  final Map<String, InkPad> _pads = <String, InkPad>{};
  final List<_Step> _undo = <_Step>[];
  final List<_Step> _redo = <_Step>[];

  /// The most steps undo remembers: as many as a drawing does.
  static const int _historyLimit = 200;

  final _Caret _caret = _Caret();

  /// Changes when the caret moves or its style does.
  Listenable get caret => _caret;

  /// The note as it is filed: folder, tags, links, colour, pin. Its words may
  /// be older than what is on screen.
  Note get note => _note;

  /// Whether it has been stored.
  bool get isStored => _stored;

  /// Whether it was deleted meanwhile.
  bool get isGone => _gone;

  /// The blocks. Drawings in it are as they were when the note was opened.
  NoteDocument get document => _document;

  /// The title.
  String get title => _title.text;

  /// The paper.
  NotePage get page => _page;
  set page(NotePage value) {
    if (value == _page) return;
    _record();
    _page = value;
    _changed();
  }

  final ValueNotifier<NoteSpan?> _span = ValueNotifier<NoteSpan?>(null);

  /// The selection that reaches over lines, or `null`. One inside a line is its
  /// field's own.
  ValueListenable<NoteSpan?> get span => _span;

  /// Whether nothing has been written or drawn.
  bool get isBlank => _composed().isBlank;

  // The sheet.

  NoteDocument? _listed;

  /// Tells [lines] what stands on the sheet now, and gives the ink on lines that
  /// are gone a new hold.
  void _list() {
    if (identical(_listed, _document)) return;
    final before = lines.items;
    _listed = _document;
    lines.items = <SheetItem>[
      const SheetItem(NoteLine.title, estimate: 40),
      const SheetItem(factsId, estimate: 0, holdsInk: false),
      for (final block in _document.blocks)
        ...switch (block) {
          TextBlock(:final id, :final text) => <SheetItem>[_estimated(id, text)],
          ChecklistBlock(:final items) => <SheetItem>[
            for (final item in items) _estimated(item.id, item.text),
          ],
          InkBlock(:final id) => <SheetItem>[
            SheetItem(id, estimate: _heightOf(block), holdsInk: false),
          ],
          final ImageBlock image => <SheetItem>[
            SheetItem(image.id, estimate: 16 + 360 * image.share / image.aspectRatio),
          ],
        },
    ];
    if (before.isNotEmpty) over.reattach(before);
  }

  /// The id of the links below the title among what stands on the sheet.
  static const String factsId = 'facts';

  double _heightOf(InkBlock block) {
    if (_pads[block.id] case final pad?) return pad.size.height;
    final height = block.drawing['h'];
    return height is num ? height.toDouble() : InkPad.leastHeight;
  }

  static SheetItem _estimated(String id, StyledText text) =>
      SheetItem(id, estimate: 5 + 25.6 * (1 + text.length ~/ 44));

  void _openInkOver() {
    final ink = over.ink;
    tools.applyTo(ink);
    ink
      ..onEdit = _drewOver
      ..addListener(() => _follows(ink))
      ..document.addListener(() {
        if (!over.isCarrying) _scheduleSave(_afterDrawing);
      });
    over.reattach(lines.items);
  }

  void _drewOver() {
    _push(const _InkStep(PageInk.id));
    if (!tools.isDrawing) startDrawing();
    notifyListeners();
  }

  @override
  void notifyListeners() {
    _list();
    super.notifyListeners();
  }

  // Lines.

  /// The line [id], showing the text it has in the note.
  NoteLine line(String id) => _lines[id] ??= _newLine(id);

  NoteLine _newLine(String id) {
    final line = NoteLine(id, _placeOf(id)?.text ?? StyledText.empty);
    line.controller.addListener(() => _caretMoved(line));
    line.focus.addListener(() => _focusMoved(line));
    return line;
  }

  _Place? _placeOf(String id) {
    if (id == NoteLine.title) return (blockId: NoteLine.title, itemId: null, text: _title);
    for (final block in _document.blocks) {
      if (block is TextBlock && block.id == id) {
        return (blockId: id, itemId: null, text: block.text);
      }
      if (block is ChecklistBlock) {
        final index = block.indexOf(id);
        if (index >= 0) return (blockId: block.id, itemId: id, text: block.items[index].text);
      }
    }
    return null;
  }

  /// The ids of the lines from the top: the title, then the text.
  List<String> get lineIds => <String>[
    NoteLine.title,
    for (final block in _document.blocks)
      if (block is TextBlock)
        block.id
      else if (block is ChecklistBlock)
        for (final item in block.items) item.id,
  ];

  /// The lines whose text is on screen or close by.
  Iterable<NoteLine> get linesOnScreen => _lines.values.where((line) => line.render != null);

  String? _current;

  /// The line the caret is or was last in.
  String? get currentLine => _current != null && _placeOf(_current!) != null ? _current : null;

  /// The block that holds the caret, unless it is in the title.
  NoteBlock? get currentBlock {
    final id = currentLine;
    return id == null ? null : _document.block(_placeOf(id)!.blockId);
  }

  void _focusMoved(NoteLine line) {
    if (_disposed || !line.focus.hasFocus) return;
    _chosenPicture.value = null;
    if (_current == line.id) return;
    _current = line.id;
    _chosen = null;
    _typing = null;
    _caret.beat();
  }

  (int, int) _lastRange = (0, 0);

  void _caretMoved(NoteLine line) {
    if (_disposed || line.id != _current) return;
    final range = line.controller.range;
    if (range == _lastRange) return;
    _lastRange = range;
    if (!_isAccepting) _chosen = null;
    _caret.beat();
  }

  /// Puts the caret into the line [id], at [offset] or at its end.
  void focus(String id, [int? offset]) {
    clearSpan();
    final line = this.line(id);
    _current = id;
    line.controller.show(line.controller.styled, caret: offset ?? line.controller.styled.length);
    // A line that was just made gets its field in the coming frame.
    if (line.focus.context != null) {
      line.focus.requestFocus();
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_disposed && _lines[id] == line) line.focus.requestFocus();
      });
      SchedulerBinding.instance.ensureVisualUpdate();
    }
    _caret.beat();
  }

  /// Puts the caret into the line above or below [id]. Returns whether there
  /// is one.
  bool focusBeside(String id, {required bool above}) {
    final ids = lineIds;
    final index = ids.indexOf(id) + (above ? -1 : 1);
    if (index < 0 || index >= ids.length) return false;
    focus(ids[index], above ? null : 0);
    return true;
  }

  /// Puts the caret at the end of the note, on a new line when a drawing or a
  /// checklist is last.
  void focusEnd() {
    if (_document.blocks.last case final TextBlock last) return focus(last.id);
    _record();
    final line = TextBlock(_app.ids.newId());
    _document = _document.inserting(_document.blocks.length, line);
    _changed();
    focus(line.id);
  }

  // Typing.

  bool _isAccepting = false;

  /// The field of the line [id] was changed to [text].
  void typed(String id, String text) {
    final line = _lines[id], place = _placeOf(id);
    if (line == null || place == null) return;
    final controller = line.controller;
    final hasMark = text.startsWith(LineTextController.mark);
    final plain = text.replaceAll(LineTextController.mark, '');
    if (!hasMark && plain == place.text.text) {
      if (_span.value != null) return deleteSpan();
      controller.show(place.text, caret: 0);
      _backspaceAtStart(place);
      return;
    }
    final offset = controller.selection.extentOffset;
    final caret = offset < 0
        ? plain.length
        : text
              .substring(0, offset.clamp(0, text.length))
              .replaceAll(LineTextController.mark, '')
              .length;
    if (_typedOver(place, plain, caret)) return;
    if (plain == place.text.text) {
      if (text != '${LineTextController.mark}$plain') controller.show(place.text, caret: caret);
      return;
    }
    _recordTyping(id);
    _isAccepting = true;
    final styled = place.text.edited(plain, caret: caret, marks: _chosen);
    _chosen = null;
    final lineBreak = plain.contains('\n');
    if (id == NoteLine.title) {
      _title = StyledText(plain.replaceAll('\n', ' ').trimLeft());
      controller.accept(_title);
      if (lineBreak) {
        _title = StyledText(_title.text.trimRight());
        controller.show(_title);
        _isAccepting = false;
        _focusBody();
        return _changed();
      }
      if (_title.text != plain) controller.show(_title, caret: caret);
    } else if (lineBreak) {
      _isAccepting = false;
      return _breakLines(place, styled, caret);
    } else {
      controller.accept(styled);
      _document = _withText(_document, place, styled);
      if (!hasMark) controller.show(styled, caret: caret);
      if (_applyShorthand(id, styled, caret)) {
        _isAccepting = false;
        return;
      }
    }
    _isAccepting = false;
    _caret.beat();
    _scheduleSave(_afterTyping);
  }

  static NoteDocument _withText(NoteDocument document, _Place place, StyledText text) =>
      switch (document.block(place.blockId)) {
        final TextBlock block => document.withBlock(block.copyWith(text: text)),
        final ChecklistBlock list when place.itemId != null => document.withBlock(
          list.withItem(list.items[list.indexOf(place.itemId!)].copyWith(text: text)),
        ),
        _ => document,
      };

  /// After Enter in the title: the caret goes to the first line below it.
  void _focusBody() {
    if (_document.blocks.first case final TextBlock first) return focus(first.id, 0);
    final line = TextBlock(_app.ids.newId());
    _document = _document.inserting(0, line);
    focus(line.id);
  }

  /// Enter, or a paste of several lines: each line break parts the line.
  void _breakLines(_Place place, StyledText styled, int caret) {
    _typing = null;
    var at = place;
    var rest = styled;
    var left = caret;
    NoteCaret? end;
    while (true) {
      final index = rest.text.indexOf('\n');
      if (index < 0) break;
      final whole = rest.delete(index, index + 1);
      final document = _withText(_document, at, whole);
      final edit = document.splitAt(
        NoteCaret(at.blockId, index, itemId: at.itemId),
        _app.ids.newId,
      );
      if (edit == null) break;
      _document = edit.document;
      final next = _placeOf(edit.caret.itemId ?? edit.caret.blockId)!;
      final from = at.itemId ?? at.blockId, to = next.itemId ?? next.blockId;
      // Ink goes with the words it was drawn on.
      if (_placeOf(from) == null || index == 0 && whole.length > 0) {
        over.handOver(from, to);
      } else if (from != to) {
        over.part(from, to);
      }
      // An empty list item turned into a paragraph: nothing was parted.
      left = left > index ? left - index - 1 : 0;
      at = next;
      rest = next.text;
      end = NoteCaret(next.blockId, left, itemId: next.itemId);
    }
    _changed();
    if (end != null) focus(end.itemId ?? end.blockId, end.offset);
  }

  void _backspaceAtStart(_Place place) {
    if (place.itemId == null && place.blockId == NoteLine.title) return;
    final edit = _document.mergeBackward(
      NoteCaret(place.blockId, 0, itemId: place.itemId),
      _app.ids.newId,
    );
    if (edit == null) {
      // At the top the caret goes on into the title; an empty line below a
      // drawing just goes.
      final index = _document.indexOf(place.blockId);
      if (index == 0) {
        focus(NoteLine.title);
        return;
      }
      final above = _document.blocks[index - 1];
      if (place.text.isEmpty) {
        _record();
        _document = _document.without(place.blockId);
        _changed();
      }
      // A second Backspace then deletes it.
      if (above is ImageBlock) choosePicture(above.id);
      return;
    }
    _record();
    final target = edit.caret.itemId ?? edit.caret.blockId;
    // Where nothing stood, the words come to stand, and their ink with them.
    if (_placeOf(target)?.text.isEmpty ?? true) {
      over.handOver(place.itemId ?? place.blockId, target);
    }
    _document = edit.document;
    _changed();
    focus(target, edit.caret.offset);
  }

  /// What a hurried hand types at the start of a line to begin a list.
  static const Map<String, TextBlockStyle?> _shorthand = <String, TextBlockStyle?>{
    '- ': TextBlockStyle.bullet,
    '* ': TextBlockStyle.bullet,
    '1. ': TextBlockStyle.numbered,
    '# ': TextBlockStyle.heading,
    '[] ': null,
  };

  bool _applyShorthand(String id, StyledText styled, int caret) {
    final block = _document.block(id);
    if (block is! TextBlock || block.style != TextBlockStyle.paragraph) return false;
    for (final MapEntry(key: typed, value: style) in _shorthand.entries) {
      if (caret != typed.length || !styled.text.startsWith(typed)) continue;
      // Undo gives the letters back.
      _record();
      _document = _document.withBlock(block.copyWith(text: styled.delete(0, typed.length)));
      style == null ? _toChecklist(id) : _toStyle(id, style);
      return true;
    }
    return false;
  }

  // Style.

  /// The marks chosen for what is typed next, when no text is selected.
  Set<TextMarkType>? _chosen;

  /// The marks the style buttons show as on.
  Set<TextMarkType> get activeMarks {
    if (_ends != null) return _spanMarks;
    final id = currentLine;
    if (id == null || id == NoteLine.title) return const <TextMarkType>{};
    final (start, end) = line(id).controller.range;
    final text = _placeOf(id)!.text;
    if (start == end) return _chosen ?? text.marksForTyping(start);
    return <TextMarkType>{
      for (final type in TextMarkType.values)
        if (text.covers(type, start, end)) type,
    };
  }

  /// Puts [type] on the selected text or takes it off; with nothing selected,
  /// on what is typed next.
  void toggleMark(TextMarkType type) {
    if (_ends != null) return _toggleSpanMark(type);
    final id = currentLine;
    if (id == null || id == NoteLine.title) return;
    final controller = line(id).controller;
    final (start, end) = controller.range;
    if (start == end) {
      final marks = activeMarks;
      _chosen = marks.contains(type)
          ? marks.difference(<TextMarkType>{type})
          : <TextMarkType>{...marks, type};
      return _caret.beat();
    }
    _record();
    final place = _placeOf(id)!;
    final styled = place.text.toggle(type, start, end);
    _document = _withText(_document, place, styled);
    _changed();
    _caret.beat();
  }

  /// Gives the line with the caret [style], or takes it off when it has it.
  void toggleStyle(TextBlockStyle style) {
    if (_ends != null) return _toggleSpanKind(LineKind.values.byName(style.name));
    final id = _lineToStyle();
    if (id == null) return;
    final block = currentBlock;
    _record();
    _toStyle(id, block is TextBlock && block.style == style ? TextBlockStyle.paragraph : style);
  }

  /// Makes the line with the caret an item to tick off, or plain text again.
  void toggleChecklist() {
    if (_ends != null) return _toggleSpanKind(LineKind.check);
    final id = _lineToStyle();
    if (id == null) return;
    _record();
    currentBlock is ChecklistBlock ? _toStyle(id, TextBlockStyle.paragraph) : _toChecklist(id);
  }

  /// The caret's line. In the title the first line of the text is meant.
  String? _lineToStyle() {
    if (currentLine != null && currentLine != NoteLine.title) return currentLine;
    final first = lineIds.skip(1).firstOrNull;
    if (first == null) {
      focusEnd();
    } else {
      focus(first);
    }
    return currentLine;
  }

  int _caretIn(String id) => line(id).controller.caret ?? 0;

  void _toStyle(String id, TextBlockStyle style) {
    final block = _document.block(_placeOf(id)!.blockId);
    if (block is ChecklistBlock) {
      // Only this item leaves the list, not all of it.
      final index = block.indexOf(id), offset = _caretIn(id);
      final above = block.items.sublist(0, index), below = block.items.sublist(index + 1);
      final line = TextBlock(_app.ids.newId(), style: style, text: block.items[index].text);
      _document = _document.replacing(block.id, <NoteBlock>[
        if (above.isNotEmpty) ChecklistBlock(block.id, above),
        line,
        if (below.isNotEmpty) ChecklistBlock(above.isEmpty ? block.id : _app.ids.newId(), below),
      ]);
      over.handOver(id, line.id);
      _changed();
      return focus(line.id, offset);
    }
    _document = _document.withStyle(id, style, _app.ids.newId);
    _changed();
    _caret.beat();
  }

  void _toChecklist(String id) {
    final offset = _caretIn(id), index = _document.indexOf(id);
    final joins = index > 0 && _document.blocks[index - 1] is ChecklistBlock;
    final listId = joins ? _document.blocks[index - 1].id : null;
    _document = _document.withChecklist(id, _app.ids.newId);
    final list = _document.blocks[listId == null ? index : index - 1] as ChecklistBlock;
    over.handOver(id, list.items.last.id);
    _changed();
    focus(list.items.last.id, offset);
  }

  /// Ticks an item of a checklist, or takes the tick off.
  void toggleItem(String blockId, String itemId) {
    final list = _document.block(blockId);
    if (list is! ChecklistBlock) return;
    _record();
    _document = _document.withBlock(list.toggled(itemId));
    _changed();
  }

  /// What the selected lines all are, or the line with the caret is.
  LineKind? get activeKind {
    if (_ends != null) return _spanKind;
    return switch (currentBlock) {
      final TextBlock block => LineKind.values.byName(block.style.name),
      ChecklistBlock() => LineKind.check,
      _ => null,
    };
  }

  /// The words a task would take: what is selected, else the caret's line.
  String get textForTask {
    if (_ends case final ends?) {
      return NoteLines.plainText(_rowsIn(ends)).replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();
    }
    final id = currentLine;
    if (id == null) return title.trim();
    final text = _placeOf(id)!.text.text;
    final (start, end) = line(id).controller.range;
    return (start == end ? text : text.substring(start, end)).trim();
  }

  // Pictures.

  final ValueNotifier<String?> _chosenPicture = ValueNotifier<String?>(null);

  /// The block of the picture that was tapped, or `null`.
  ValueListenable<String?> get chosenPicture => _chosenPicture;

  /// Chooses the picture [id], or none.
  void choosePicture(String? id, {bool keepsFocus = false}) {
    if (id != null) clearSpan();
    if (id != null && !keepsFocus) {
      for (final line in _lines.values) {
        if (line.focus.hasFocus) line.focus.unfocus();
      }
    }
    _chosenPicture.value = id;
  }

  /// Puts [images] below the line with the caret, or at the end. Their files are
  /// already kept.
  void insertPictures(List<ImageBlock> images) {
    if (images.isEmpty) return;
    clearSpan();
    _record();
    final current = currentBlock;
    final blocks = <NoteBlock>[..._document.blocks];
    var at = current == null ? blocks.length : blocks.indexOf(current) + 1;
    if (current == null && blocks.last is InkBlock && blocks.last.isBlank) at--;
    if (current is TextBlock && current.isBlank && current.style == TextBlockStyle.paragraph) {
      // The empty line moves on below the pictures.
      at--;
    }
    blocks.insertAll(at, images);
    // There is always a line to go on writing in.
    if (at + images.length == blocks.length) blocks.add(TextBlock(_app.ids.newId()));
    _document = NoteDocument(blocks);
    _changed();
  }

  /// Shows the picture [id] over another part of the width. The ink on it grows
  /// and shrinks with it.
  void resizePicture(String id, double share) {
    final block = _document.block(id);
    if (block is! ImageBlock || block.share == share) return;
    _record();
    final next = block.withShare(share);
    over.resizeOn(id, next.share / block.share);
    _document = _document.withBlock(next);
    _changed();
  }

  /// Whether the picture [id] can go further up or down.
  bool canMovePicture(String id, {required bool up}) {
    final index = _document.indexOf(id);
    return up ? index > 0 : index >= 0 && index < _document.blocks.length - 1;
  }

  /// Moves the picture [id] past the block above or below it.
  void movePicture(String id, {required bool up}) {
    if (!canMovePicture(id, up: up)) return;
    _record();
    final index = _document.indexOf(id);
    _document = _document.moving(id, up ? index - 1 : index + 1);
    _changed();
  }

  /// Takes the picture [id] out of the note.
  void removePicture(String id) {
    if (_document.indexOf(id) < 0) return;
    _record();
    _chosenPicture.value = null;
    _document = _document.without(id);
    if (_document.blocks.isEmpty) {
      _document = NoteDocument(<NoteBlock>[TextBlock(_app.ids.newId())]);
    }
    _changed();
  }

  // Drawing.

  /// The drawing of [block].
  InkPad pad(InkBlock block) => _pads[block.id] ??= _newPad(block);

  InkPad _newPad(InkBlock block) {
    final pad = InkPad(block, readPicture: readPicture);
    void attach() {
      final ink = pad.ink;
      if (ink == null) return;
      pad.removeListener(attach);
      tools.applyTo(ink);
      ink
        ..onEdit = (() => _drew(pad))
        ..addListener(() => _follows(ink))
        ..document.addListener(() {
          pad.dropStandIn();
          _scheduleSave(_afterDrawing);
        });
    }

    pad.addListener(attach);
    attach();
    return pad;
  }

  void _applyTools() {
    tools.applyTo(over.ink);
    for (final pad in _pads.values) {
      if (pad.ink case final ink?) tools.applyTo(ink);
    }
  }

  void _drew(InkPad pad) {
    _push(_InkStep(pad.id));
    if (!tools.isDrawing) startDrawing();
    if (pad.growAfterStroke()) {
      final index = _document.indexOf(pad.id);
      final below = index + 1 < _document.blocks.length ? _document.blocks[index + 1] : null;
      if (index >= 0 && below is! InkBlock) {
        _document = _document.inserting(index + 1, InkBlock(_app.ids.newId()));
      }
    }
    notifyListeners();
  }

  /// Gets the note ready for the pen: there is a drawing at its end with at
  /// least [room] sheet units of paper to write on.
  void startDrawing({double room = InkPad.leastHeight}) {
    final last = _document.blocks.last;
    if (last is! InkBlock) {
      final block = InkBlock(_app.ids.newId());
      // An empty line at the end would only be a gap.
      _document = last is TextBlock && last.isBlank
          ? _document.replacing(last.id, <NoteBlock>[block])
          : _document.inserting(_document.blocks.length, block);
      _dropLostLines();
    }
    final pad = this.pad(_document.blocks.last as InkBlock);
    if (pad.ink case final ink?) {
      final inked = ink.document.value.strokes.fold<double>(
        0,
        (most, stroke) => stroke.bottom > most ? stroke.bottom : most,
      );
      pad.growTo((inked == 0 ? 0 : inked + InkPad.heightStep) + room);
    }
    _chosenPicture.value = null;
    clearSpan();
    tools.isDrawing = true;
    notifyListeners();
  }

  /// Back to the keyboard. Paper that was not drawn on goes again.
  void stopDrawing() {
    tools.isDrawing = false;
    final blank = _document.blocks.reversed
        .takeWhile(
          (block) => block is InkBlock && (_pads[block.id]?.drawing ?? block.drawing).isEmpty,
        )
        .toList();
    for (final block in blank) {
      _document = _document.without(block.id);
    }
    if (_document.blocks.isEmpty) {
      _document = NoteDocument(<NoteBlock>[TextBlock(_app.ids.newId())]);
    }
    notifyListeners();
  }

  // Chosen ink.

  final ValueNotifier<InkController?> _chosenInk = ValueNotifier<InkController?>(null);

  /// The drawing in which the lasso has chosen something, or `null`.
  ValueListenable<InkController?> get chosenInk => _chosenInk;

  void _follows(InkController ink) {
    tools.learnFrom(ink);
    final chosen = _chosenInk.value;
    if (ink.hasSelection && chosen != ink) {
      _chosenInk.value = ink;
      // One selection at a time in the whole note.
      chosen?.clearSelection();
    } else if (!ink.hasSelection && chosen == ink) {
      _chosenInk.value = null;
    }
  }

  /// Copies the chosen ink.
  void copyInk() {
    final ink = _chosenInk.value;
    if (ink != null) InkClipboard.strokes.value = ink.selectedStrokes;
  }

  /// Copies the chosen ink and takes it off the page.
  void cutInk() {
    copyInk();
    deleteInk();
  }

  /// Takes the chosen ink off the page.
  void deleteInk() => _chosenInk.value?.deleteSelection();

  /// Pastes ink with its middle at [at], in sheet units from the top of the
  /// sheet, and leaves it chosen.
  void pasteInk(Offset at) {
    final strokes = InkClipboard.strokes.value;
    if (strokes == null) return;
    tools.tool = InkTool.lasso;
    final item = lines.itemAt(at.dy);
    final block = item == null ? null : _document.block(item.id);
    final top = item == null ? 0.0 : lines.topOf(item.id)!;
    final ink = block is InkBlock && at.dy < top + lines.heightOf(block.id) ? pad(block).ink : null;
    ink == null ? over.ink.paste(strokes, at) : ink.paste(strokes, at - Offset(0, top));
  }

  /// Wipes every drawing in view of the pen. One step to undo for each.
  void clearDrawings() {
    for (final block in _document.blocks.whereType<InkBlock>()) {
      _pads[block.id]?.ink?.clear();
    }
    over.ink.clear();
  }

  /// Whether anything is drawn.
  bool get hasInk =>
      !over.isEmpty ||
      _document.blocks.whereType<InkBlock>().any(
        (block) => (_pads[block.id]?.drawing ?? block.drawing).isNotEmpty,
      );

  // Undo.

  /// Whether [undo] would do anything.
  bool get canUndo => _undo.isNotEmpty;

  /// Whether [redo] would do anything.
  bool get canRedo => _redo.isNotEmpty;

  String? _typing;
  DateTime _typedAt = DateTime.fromMillisecondsSinceEpoch(0);

  _TextStep get _present => _TextStep(
    _title,
    _document,
    _page,
    over.strokes,
    currentLine,
    currentLine == null ? 0 : _caretIn(currentLine!),
  );

  void _push(_Step step) {
    _undo.add(step);
    if (_undo.length > _historyLimit) _undo.removeAt(0);
    _redo.clear();
  }

  void _record() {
    _typing = null;
    _push(_present);
  }

  /// Letters typed one after another in one line are taken back together.
  void _recordTyping(String id) {
    final now = _app.clock.now();
    final goesOn = _typing == id && now.difference(_typedAt) < const Duration(milliseconds: 1200);
    _typedAt = now;
    if (goesOn) return;
    _push(_present);
    _typing = id;
    notifyListeners();
  }

  /// Takes the latest change back, be it typed or drawn.
  void undo() => _travel(_undo, _redo, (ink) => ink.canUndo ? ink.undo : null);

  /// Brings back what was last undone.
  void redo() => _travel(_redo, _undo, (ink) => ink.canRedo ? ink.redo : null);

  void _travel(
    List<_Step> from,
    List<_Step> to,
    VoidCallback? Function(InkController ink) inkStep,
  ) {
    if (from.isEmpty) return;
    _typing = null;
    _chosen = null;
    clearSpan();
    switch (from.removeLast()) {
      case final _InkStep step:
        final isOver = step.blockId == PageInk.id;
        final ink = isOver ? over.ink : _pads[step.blockId]?.ink;
        final act = ink == null ? null : inkStep(ink);
        if (act == null) return _travel(from, to, inkStep);
        // A drawing that was taken out with the text is back with its ink.
        if (!isOver && _document.block(step.blockId) == null) {
          _document = _document.inserting(_document.blocks.length, InkBlock(step.blockId));
        }
        act();
        to.add(step);
        _changed();
      case final _TextStep step:
        to.add(_present);
        _title = step.title;
        _document = step.document;
        _page = step.page;
        over.restore(step.ink);
        _changed();
        final line = step.line;
        if (tools.isDrawing) {
          if (_document.blocks.last is! InkBlock) startDrawing();
        } else if (line != null && _placeOf(line) != null) {
          focus(line, step.caret);
        }
    }
  }

  // Changing and saving.

  /// The blocks changed: fields follow, and the note is saved soon.
  void _changed() {
    for (final line in _lines.values) {
      if (_placeOf(line.id) case final place?) line.controller.show(place.text);
    }
    _dropLostLines();
    notifyListeners();
    _scheduleSave(_afterTyping);
  }

  void _dropLostLines() {
    final picture = _chosenPicture.value;
    if (picture != null && _document.block(picture) == null) _chosenPicture.value = null;
    final lost = <NoteLine>[
      for (final line in _lines.values)
        if (_placeOf(line.id) == null) line,
    ];
    if (lost.isEmpty) return;
    for (final line in lost) {
      _lines.remove(line.id);
    }
    // Their fields are still there until the next frame has been built.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      for (final line in lost) {
        line.dispose();
      }
    });
  }

  static const Duration _afterTyping = Duration(milliseconds: 600);
  static const Duration _afterDrawing = Duration(milliseconds: 1400);

  /// No change waits longer than this, however busy the hand.
  static const Duration _longestWait = Duration(seconds: 6);

  Timer? _saveTimer;
  DateTime? _dirtySince;
  Future<void> _saving = Future<void>.value();

  void _scheduleSave(Duration wait) {
    if (_disposed) return;
    final now = _app.clock.now();
    _dirtySince ??= now;
    final left = _longestWait - now.difference(_dirtySince!);
    _saveTimer?.cancel();
    _saveTimer = Timer(left < wait ? (left.isNegative ? Duration.zero : left) : wait, () {
      // Not under a moving pen: the page would hesitate.
      if (over.ink.isInteracting || _pads.values.any((pad) => pad.ink?.isInteracting ?? false)) {
        return _scheduleSave(_afterTyping);
      }
      _saveQuietly();
    });
  }

  /// Stores in the background. A failure is reported and tried again later.
  void _saveQuietly() => unawaited(
    flush()
        .then<void>((_) {})
        .onError<Object>(
          (error, stack) => FlutterError.reportError(
            FlutterErrorDetails(exception: error, stack: stack, library: 'disciline notes'),
          ),
        ),
  );

  /// The note as it would be stored: drawings as they are now, without those
  /// that hold nothing.
  Note _composed() => _note.copyWith(
    title: _title.text.trim(),
    page: _page,
    inkOver: over.toJson(),
    document: NoteDocument(<NoteBlock>[
      for (final block in _document.blocks)
        if (block is! InkBlock)
          block
        else if (_pads[block.id]?.drawing ?? block.drawing case final drawing
            when drawing.isNotEmpty)
          InkBlock(block.id, drawing),
    ]),
  );

  /// Stores what has not been stored yet. Returns the note as it is now.
  Future<Note> flush() {
    _saveTimer?.cancel();
    final isDirty = _dirtySince != null;
    _dirtySince = null;
    final note = _composed();
    if (!isDirty || _gone) return _saving.then((_) => note);
    final saved = _saving.then((_) async {
      try {
        final stored = await _app.notes.saveContent(note);
        if (!note.isBlank) _stored = true;
        return stored;
      } on RecordNotFoundException {
        _gone = true;
        return note;
      } on Object {
        // It is still unsaved: try again with the next change or in a moment.
        if (isDirty) _scheduleSave(_longestWait);
        rethrow;
      }
    });
    _saving = saved.then((_) {}, onError: (_) {});
    return saved;
  }

  /// Ends the visit: saves, and removes the note when nothing is left in it.
  /// Returns the note, or `null` when there is none.
  Future<Note?> close() async {
    final wasStored = _stored;
    final settings = _app.settings;
    unawaited(settings.update((s) => s.copyWith(notes: tools.store(s.notes))));
    final note = await flush();
    if (_gone) return null;
    if (!note.isBlank) return note;
    if (wasStored || _stored) await _app.notes.delete(<String>[note.id]);
    return null;
  }

  void _follow(Note? stored) {
    if (stored == null || _disposed) return;
    _stored = true;
    final wasGone = _gone;
    _gone = stored.isDeleted;
    final before = _note;
    _note = stored;
    final isFiledAnew =
        before.folderId != stored.folderId ||
        before.color != stored.color ||
        before.isPinned != stored.isPinned ||
        before.isArchived != stored.isArchived ||
        !listEquals(before.tags, stored.tags) ||
        !listEquals(before.links, stored.links);
    if (isFiledAnew || wasGone != _gone) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _saveTimer?.cancel();
    unawaited(_subscription.cancel());
    tools.dispose();
    lines.dispose();
    over.dispose();
    _caret.dispose();
    _chosenInk.dispose();
    _chosenPicture.dispose();
    _span.dispose();
    for (final line in _lines.values) {
      line.dispose();
    }
    for (final pad in _pads.values) {
      pad.dispose();
    }
    super.dispose();
  }
}

class _Caret extends ChangeNotifier {
  void beat() => notifyListeners();
}
