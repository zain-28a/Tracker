import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'ink_document.dart';
import 'ink_eraser.dart';
import 'ink_history.dart';
import 'ink_live.dart';
import 'ink_smoother.dart';
import 'ink_stroke.dart';
import 'ink_style.dart';
import 'ink_viewport.dart';

/// What the pointer does on the page.
enum InkTool {
  /// Draws with the pen.
  pen,

  /// Draws with the highlighter.
  highlighter,

  /// Erases, in the way chosen by [InkController.eraserMode].
  eraser,
}

/// What a single finger does.
enum InkFingerMode {
  /// Draws until a stylus is seen, then moves the page.
  automatic,

  /// Always draws, except while a stylus is in use.
  draw,

  /// Always moves the page.
  pan,
}

/// The state of a drawing: its content, the chosen tools, undo and redo, and
/// the view. Give it to an `InkCanvas` and build a toolbar on it.
///
/// It notifies its listeners when a tool setting, the undo state or the
/// finished content changes; not while the pen moves. [document] is itself
/// listenable for saving, and [viewport] for a zoom readout.
class InkController extends ChangeNotifier {
  /// Creates a controller showing [document].
  InkController({InkDocument? document, int historyLimit = 200, double maxZoom = 6})
    : _history = InkHistory(limit: historyLimit) {
    final initial = document ?? InkDocument();
    _document = ValueNotifier<InkDocument>(initial);
    viewport = InkViewport(page: _pageOf(initial), maxZoom: maxZoom);
  }

  final InkHistory _history;
  late final ValueNotifier<InkDocument> _document;

  /// The zoom and position of the page.
  late final InkViewport viewport;

  /// The stroke or eraser under the pointer.
  final InkLiveLayer live = InkLiveLayer();

  InkTool _tool = InkTool.pen;
  int _penColor = InkStyle.white;
  double _penWidth = InkStyle.penWidths[1];
  int _highlighterColor = InkStyle.highlighterPalette.first;
  double _highlighterWidth = InkStyle.highlighterWidths[1];
  InkEraserMode _eraserMode = InkEraserMode.partial;
  double _eraserWidth = InkStyle.eraserWidths[1];
  InkFingerMode _fingerMode = InkFingerMode.automatic;
  bool _stylusSeen = false;

  // While the pointer is down.
  InkLiveStroke? _drawing;
  Offset? _erasedTo;
  List<InkStroke>? _beforeErasing;

  // What an eraser changed since a canvas last drew, in page units, as long as
  // nothing else changed.
  Rect? _erased;
  bool _onlyErased = true;

  bool _disposed = false;

  /// Called after each edit that [undo] can take back: a stroke, an erasure, a
  /// [clear]. For a screen whose undo spans more than this drawing.
  VoidCallback? onEdit;

  /// The content. Listen to this to save; while erasing it changes with
  /// every movement, so save after a pause or when [isInteracting] is false.
  ValueListenable<InkDocument> get document => _document;

  /// The tool in use.
  InkTool get tool => _tool;
  set tool(InkTool value) => _set(value != _tool, () => _tool = value);

  /// The pen's colour as 0xAARRGGBB. White by default.
  int get penColor => _penColor;
  set penColor(int value) => _set(value != _penColor, () => _penColor = value);

  /// The pen's nominal width in page units.
  double get penWidth => _penWidth;
  set penWidth(double value) => _set(_checkWidth(value) != _penWidth, () => _penWidth = value);

  /// The highlighter's colour as 0xAARRGGBB; give it opaque, the canvas makes
  /// it translucent.
  int get highlighterColor => _highlighterColor;
  set highlighterColor(int value) =>
      _set(value != _highlighterColor, () => _highlighterColor = value);

  /// The highlighter's width in page units.
  double get highlighterWidth => _highlighterWidth;
  set highlighterWidth(double value) =>
      _set(_checkWidth(value) != _highlighterWidth, () => _highlighterWidth = value);

  /// Whether the eraser takes whole strokes or only what it passes over.
  InkEraserMode get eraserMode => _eraserMode;
  set eraserMode(InkEraserMode value) => _set(value != _eraserMode, () => _eraserMode = value);

  /// The eraser's width in screen pixels, so zooming in makes it finer.
  double get eraserWidth => _eraserWidth;
  set eraserWidth(double value) =>
      _set(_checkWidth(value) != _eraserWidth, () => _eraserWidth = value);

  /// What a single finger does.
  InkFingerMode get fingerMode => _fingerMode;
  set fingerMode(InkFingerMode value) => _set(value != _fingerMode, () => _fingerMode = value);

  /// Whether a stylus has been used here. It can be set from a stored
  /// setting, so a stylus owner's palm is ignored from the first touch.
  bool get stylusSeen => _stylusSeen;
  set stylusSeen(bool value) => _set(value != _stylusSeen, () => _stylusSeen = value);

  /// Whether one finger draws or erases at the moment.
  bool get fingerDraws => switch (_fingerMode) {
    InkFingerMode.automatic => !_stylusSeen,
    InkFingerMode.draw => true,
    InkFingerMode.pan => false,
  };

  /// Whether a stroke or an erasure is under way.
  bool get isInteracting => _drawing != null || _beforeErasing != null;

  /// Whether [undo] would do anything.
  bool get canUndo => _history.canUndo;

  /// Whether [redo] would do anything.
  bool get canRedo => _history.canRedo;

  /// Shows another document and forgets the undo history.
  void load(InkDocument document) {
    cancelStroke();
    _history.clear();
    _document.value = document;
    _onlyErased = false;
    viewport.page = _pageOf(document);
    viewport.reset();
    notifyListeners();
  }

  /// Undoes the last stroke, erasure or [clear].
  void undo() => _travel(_history.undo);

  /// Brings back what was last undone.
  void redo() => _travel(_history.redo);

  /// Removes every stroke. Can be undone.
  void clear() {
    cancelStroke();
    if (_document.value.isEmpty) return;
    _commit(_document.value.strokes, const <InkStroke>[]);
  }

  /// Changes what is printed on the page. A setting of the page, not an
  /// edit: undo does not touch it.
  void setBackground(InkBackground background) {
    if (background == _document.value.background) return;
    _document.value = _document.value.copyWith(background: background);
    notifyListeners();
  }

  /// Changes the page's size, for example to add room at the bottom. Strokes
  /// stay where they are; undo does not touch it.
  void setPageSize(double width, double height) {
    final current = _document.value;
    if (width == current.pageWidth && height == current.pageHeight) return;
    cancelStroke();
    _document.value = current.copyWith(pageWidth: width, pageHeight: height);
    viewport.page = Size(width, height);
    notifyListeners();
  }

  // Called by the canvas's input.

  /// Puts the pointer down. [precise] is true for a stylus. [erase] uses the
  /// eraser whatever the tool, for a stylus's eraser end or button.
  void beginStroke(InkSample sample, {bool precise = false, bool erase = false}) {
    cancelStroke();
    if (erase || _tool == InkTool.eraser) {
      _beforeErasing = _document.value.strokes;
      _eraseTo(sample.position);
      return;
    }
    final highlighter = _tool == InkTool.highlighter;
    final stroke = InkLiveStroke(
      brush: highlighter ? InkBrush.highlighter : InkBrush.pen,
      color: highlighter ? _highlighterColor : _penColor,
      width: highlighter ? _highlighterWidth : _penWidth,
      scale: viewport.scale,
      toPage: viewport.toPage,
      precise: precise,
    )..add(sample);
    _drawing = stroke;
    live.showStroke(stroke);
  }

  /// Moves the pointer.
  void extendStroke(InkSample sample) {
    final stroke = _drawing;
    if (stroke != null) {
      stroke.add(sample);
      live.showStroke(stroke);
    } else if (_beforeErasing != null) {
      _eraseTo(sample.position);
    }
  }

  /// Lifts the pointer: the stroke or erasure becomes one undoable edit.
  void endStroke() {
    final stroke = _drawing;
    final before = _beforeErasing;
    _drawing = null;
    _beforeErasing = null;
    _erasedTo = null;
    live.clear();
    final strokes = _document.value.strokes;
    if (stroke != null) {
      _commit(strokes, <InkStroke>[...strokes, stroke.finish()]);
    } else if (before != null && !identical(before, strokes)) {
      _commit(before, strokes);
    }
  }

  /// Drops the stroke under way and puts back anything just erased.
  void cancelStroke() {
    final before = _beforeErasing;
    if (_drawing == null && before == null) return;
    _drawing = null;
    _beforeErasing = null;
    _erasedTo = null;
    live.clear();
    if (before != null && !identical(before, _document.value.strokes)) _show(before);
  }

  /// Drops whatever the hand was doing and brings the page to rest, once the
  /// canvas it was done on is gone or disabled.
  void release() {
    if (_disposed) return;
    cancelStroke();
    final (:zoom, :offset) = viewport.settled;
    viewport
      ..moveTo(zoom, offset)
      ..isMoving = false;
  }

  void _eraseTo(Offset position) {
    final at = viewport.toPage(position);
    final radius = _eraserWidth / 2 / viewport.scale;
    final sweep = InkEraserSweep(from: _erasedTo ?? at, to: at, radius: radius);
    _erasedTo = at;
    final remaining = sweep.apply(_document.value.strokes, _eraserMode);
    if (remaining != null) {
      final area = sweep.bounds.inflate(_eraserReach);
      final erased = _erased?.expandToInclude(area) ?? area;
      final onlyErased = _onlyErased && _eraserMode == InkEraserMode.partial;
      _show(remaining);
      _onlyErased = onlyErased;
      _erased = erased;
    }
    live.showEraser(InkEraserTip(at, radius));
  }

  /// How far from the eraser's tip a cut can still show: the widest line
  /// reaching under it, with its round end.
  static const double _eraserReach = 30;

  /// The part of the page that changed since this was last asked, when only
  /// the partial eraser was at work; `null` when it may be anywhere. For the
  /// canvas.
  Rect? takeErasedArea() {
    final area = _onlyErased ? _erased : null;
    _erased = null;
    _onlyErased = true;
    return area;
  }

  void _travel(List<InkStroke>? Function(List<InkStroke>) step) {
    cancelStroke();
    final strokes = step(_document.value.strokes);
    if (strokes == null) return;
    _show(strokes);
    notifyListeners();
  }

  void _commit(List<InkStroke> before, List<InkStroke> after) {
    _history.push(InkEdit.between(before, after));
    if (!identical(after, _document.value.strokes)) _show(after);
    notifyListeners();
    onEdit?.call();
  }

  void _show(List<InkStroke> strokes) {
    _onlyErased = false;
    _document.value = _document.value.copyWith(strokes: strokes);
  }

  void _set(bool changed, VoidCallback apply) {
    if (!changed) return;
    apply();
    notifyListeners();
  }

  static double _checkWidth(double value) {
    if (!(value > 0 && value.isFinite)) throw ArgumentError.value(value, 'width');
    return value;
  }

  static Size _pageOf(InkDocument document) => Size(document.pageWidth, document.pageHeight);

  @override
  void dispose() {
    _disposed = true;
    _document.dispose();
    live.dispose();
    viewport.dispose();
    super.dispose();
  }
}
