import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'ink_document.dart';
import 'ink_eraser.dart';
import 'ink_history.dart';
import 'ink_live.dart';
import 'ink_outline.dart';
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

  /// Draws a loop around strokes to choose them, then moves and resizes them.
  lasso,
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

  /// Creates the controller of a sheet that lies over content which scrolls and
  /// changes, such as a page of text. [place] tells where the sheet's top left
  /// corner is on the canvas. The strokes stand on that content; see
  /// [anchoring], [placing] and [arranging].
  InkController.over({
    required InkDocument document,
    required Offset Function() place,
    int historyLimit = 200,
  }) : _history = InkHistory(limit: historyLimit) {
    _document = ValueNotifier<InkDocument>(document);
    viewport = InkViewport.driven(page: _pageOf(document), place: place);
  }

  /// Gives strokes that are new after an edit what they stand on. It gets all
  /// strokes and returns as many in the same order.
  List<InkStroke> Function(List<InkStroke> strokes)? anchoring;

  /// Puts a stroke that undo brings back where its anchor is by now.
  InkStroke Function(InkStroke stroke)? placing;

  /// The strokes at the places their anchors have in the frame being painted.
  /// Asked while painting; it must change nothing.
  List<InkStroke> Function(List<InkStroke> strokes)? arranging;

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

  // The chosen strokes, by their places in the document, lowest first.
  List<int> _selected = const <int>[];
  Rect? _selection;
  _Hold? _hold;
  // What the canvas shows while the chosen strokes are in the hand.
  List<InkStroke>? _left;

  /// Called after each edit that [undo] can take back: a stroke, an erasure, a
  /// [clear]. For a screen whose undo spans more than this drawing.
  VoidCallback? onEdit;

  /// The content. Listen to this to save; while erasing it changes with
  /// every movement, so save after a pause or when [isInteracting] is false.
  ValueListenable<InkDocument> get document => _document;

  /// The tool in use.
  InkTool get tool => _tool;
  set tool(InkTool value) => _set(value != _tool, () {
    cancelStroke();
    _select(const <int>[]);
    _tool = value;
  });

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
  bool get isInteracting => _drawing != null || _beforeErasing != null || _hold != null;

  /// The finished strokes to paint: without those that are in the hand, which
  /// the live layer shows.
  List<InkStroke> get shownStrokes {
    final strokes = _left ?? _document.value.strokes;
    return arranging?.call(strokes) ?? strokes;
  }

  /// Whether strokes are chosen.
  bool get hasSelection => _selected.isNotEmpty;

  /// The frame around the chosen strokes, in page units.
  Rect? get selection => _selection;

  /// The chosen strokes, bottom first.
  List<InkStroke> get selectedStrokes => <InkStroke>[
    for (final i in _selected) _document.value.strokes[i],
  ];

  /// Whether [undo] would do anything.
  bool get canUndo => _history.canUndo;

  /// Whether [redo] would do anything.
  bool get canRedo => _history.canRedo;

  /// Shows another document and forgets the undo history.
  void load(InkDocument document) {
    cancelStroke();
    _select(const <int>[]);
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

  /// Puts other strokes, or the same at other places, on the page without
  /// making an edit of it, for a screen that keeps them in step with something
  /// else. The history goes on to fit as long as their number and order do.
  void replaceStrokes(List<InkStroke> strokes) {
    if (identical(strokes, _document.value.strokes)) return;
    final keeps = strokes.length == _document.value.strokes.length;
    if (!keeps) cancelStroke();
    _show(strokes);
    if (hasSelection) _select(keeps ? _selected : const <int>[]);
  }

  // The chosen strokes.

  /// Chooses nothing.
  void clearSelection() {
    if (!hasSelection) return;
    cancelStroke();
    _select(const <int>[]);
    notifyListeners();
  }

  /// Chooses every stroke.
  void selectAll() {
    cancelStroke();
    _select(List<int>.generate(_document.value.strokes.length, (i) => i));
    notifyListeners();
  }

  /// Deletes the chosen strokes. Can be undone.
  void deleteSelection() {
    if (!hasSelection) return;
    cancelStroke();
    final chosen = _selected.toSet(), strokes = _document.value.strokes;
    _commit(strokes, <InkStroke>[
      for (final (i, stroke) in strokes.indexed)
        if (!chosen.contains(i)) stroke,
    ]);
  }

  /// Gives the chosen strokes another [color]. Can be undone.
  void recolorSelection(int color) {
    if (!hasSelection) return;
    cancelStroke();
    _changeSelection((stroke) => stroke.recolored(color));
  }

  /// Adds [strokes] on top with their middle at [at], as far as the page has
  /// room there, and chooses them. Can be undone.
  void paste(List<InkStroke> strokes, Offset at) {
    if (strokes.isEmpty) return;
    cancelStroke();
    final bounds = _boundsOf(strokes);
    final by = _inPage(bounds.shift(at - bounds.center)).topLeft - bounds.topLeft;
    final present = _document.value.strokes;
    _commit(present, <InkStroke>[
      ...present,
      for (final stroke in strokes) stroke.transformed(by: by),
    ], select: List<int>.generate(strokes.length, (i) => present.length + i));
  }

  void _changeSelection(InkStroke Function(InkStroke stroke) change) {
    final chosen = _selected.toSet(), strokes = _document.value.strokes;
    _commit(strokes, <InkStroke>[
      for (final (i, stroke) in strokes.indexed) chosen.contains(i) ? change(stroke) : stroke,
    ], select: _selected);
  }

  void _select(List<int> chosen) {
    _selected = chosen;
    _selection = chosen.isEmpty ? null : _boundsOf(selectedStrokes);
    live.showSelection(_selection);
  }

  static Rect _boundsOf(List<InkStroke> strokes) =>
      strokes.map((stroke) => stroke.paintBounds).reduce((a, b) => a.expandToInclude(b));

  /// [area] moved into the page; at its top left where it is larger.
  Rect _inPage(Rect area) {
    final page = viewport.page;
    return Offset(
          area.left.clamp(0, math.max(0, page.width - area.width)).toDouble(),
          area.top.clamp(0, math.max(0, page.height - area.height)).toDouble(),
        ) &
        area.size;
  }

  /// How near a corner of the frame, and how far outside it, a hand still takes
  /// hold of it, in pixels.
  static const double _cornerReach = 24;
  static const double _frameReach = 10;

  /// Whether a pointer at [position] on the canvas would take hold of the
  /// chosen strokes.
  bool grabsSelection(Offset position) => _gripAt(viewport.toPage(position)) != null;

  /// The corner that stays while the frame is resized from [at], or the zero
  /// size for moving it; `null` when [at] is outside.
  ({Offset? pivot, Offset corner})? _gripAt(Offset at) {
    final frame = _selection;
    if (frame == null) return null;
    final reach = _cornerReach / viewport.scale;
    final corners = <(Offset, Offset)>[
      (frame.bottomRight, frame.topLeft),
      (frame.bottomLeft, frame.topRight),
      (frame.topRight, frame.bottomLeft),
      (frame.topLeft, frame.bottomRight),
    ];
    // In a small frame the middle is for moving.
    final middle = Rect.fromCenter(
      center: frame.center,
      width: frame.width / 2,
      height: frame.height / 2,
    );
    if (!middle.contains(at)) {
      corners.sort((a, b) => (a.$1 - at).distance.compareTo((b.$1 - at).distance));
      final (corner, pivot) = corners.first;
      if ((corner - at).distance <= reach) return (pivot: pivot, corner: corner);
    }
    return frame.inflate(_frameReach / viewport.scale).contains(at)
        ? (pivot: null, corner: at)
        : null;
  }

  void _beginLasso(Offset position) {
    final at = viewport.toPage(position);
    final grip = _gripAt(at);
    if (grip == null) {
      if (hasSelection) {
        _select(const <int>[]);
        notifyListeners();
      }
      final loop = _Loop(at);
      _hold = loop;
      live.showLoop(loop.points);
      return;
    }
    _hold = _Grip(at, grip.pivot, grip.corner);
  }

  void _extendLasso(Offset position) {
    final at = viewport.toPage(position);
    switch (_hold) {
      case final _Loop loop:
        if ((at - loop.points.last).distance * viewport.scale < 2) return;
        loop.points.add(at);
        live.showLoop(loop.points);
      case final _Grip grip:
        // A touch meant to choose must not shift what it touches.
        if (grip.lift == null && (at - grip.from).distance * viewport.scale < 4) return;
        final frame = _selection!;
        final lift = grip.lift ??= _liftUp(grip.pivot ?? frame.center);
        if (grip.pivot case final pivot?) {
          final reach = grip.corner - pivot;
          // How far along the diagonal the corner was drawn.
          final along =
              ((at - grip.from + reach).dx * reach.dx + (at - grip.from + reach).dy * reach.dy) /
              math.max(1, reach.distanceSquared);
          lift.scale = along.clamp(_leastScale(frame), _mostScale(frame, pivot)).toDouble();
        } else {
          lift.by = _inPage(frame.shift(at - grip.from)).topLeft - frame.topLeft;
        }
        live.showLift(lift, lift.frameOf(frame));
      case null:
        break;
    }
  }

  static double _leastScale(Rect frame) => math.min(1, 14 / math.max(1, frame.longestSide));

  double _mostScale(Rect frame, Offset pivot) {
    final page = viewport.page;
    final across = pivot.dx <= frame.left ? page.width - pivot.dx : pivot.dx;
    final down = pivot.dy <= frame.top ? page.height - pivot.dy : pivot.dy;
    return math.max(
      1,
      math.min(across / math.max(1, frame.width), down / math.max(1, frame.height)),
    );
  }

  InkLift _liftUp(Offset pivot) {
    final chosen = _selected.toSet();
    final strokes = _document.value.strokes;
    final lift = InkLift(selectedStrokes, pivot);
    _onlyErased = false;
    _left = <InkStroke>[
      for (final (i, stroke) in strokes.indexed)
        if (!chosen.contains(i)) stroke,
    ];
    live.beatContent();
    return lift;
  }

  void _endLasso() {
    final hold = _hold;
    _hold = null;
    if (hold is _Loop) {
      live.showLoop(null);
      _select(_strokesIn(hold.points));
      notifyListeners();
    } else if (hold is _Grip && hold.lift != null) {
      final lift = hold.lift!;
      _dropLift();
      _changeSelection(
        (stroke) => stroke.transformed(scale: lift.scale, pivot: lift.pivot, by: lift.by),
      );
      lift.dispose();
    }
  }

  void _dropLift() {
    if (_left == null) return;
    _left = null;
    _onlyErased = false;
    live
      ..showLift(null, _selection)
      ..beatContent();
  }

  /// The strokes a loop through [points] is about: those with most of
  /// themselves inside, or the one under it when it was no more than a tap.
  List<int> _strokesIn(List<Offset> points) {
    final strokes = _document.value.strokes;
    final loop = Path()..addPolygon(points, true);
    final bounds = loop.getBounds();
    if (bounds.longestSide * viewport.scale < 10) {
      final tap = InkEraserSweep(from: points.first, to: points.last, radius: 10 / viewport.scale);
      final under = strokes.lastIndexWhere(tap.touches);
      return under < 0 ? const <int>[] : <int>[under];
    }
    return <int>[
      for (final (i, stroke) in strokes.indexed)
        if (bounds.overlaps(stroke.paintBounds) && _isInside(stroke, loop)) i,
    ];
  }

  static bool _isInside(InkStroke stroke, Path loop) {
    // A sample of a long line says as much as all of it.
    final step = math.max(1, stroke.length ~/ 64);
    var inside = 0, asked = 0;
    for (var i = 0; i < stroke.length; i += step) {
      final point = stroke.pointAt(i);
      asked++;
      if (loop.contains(Offset(point.x, point.y))) inside++;
    }
    return inside * 5 >= asked * 3;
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
    if (_tool == InkTool.lasso) return _beginLasso(sample.position);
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
    } else if (_hold != null) {
      _extendLasso(sample.position);
    }
  }

  /// Lifts the pointer: the stroke or erasure becomes one undoable edit.
  void endStroke() {
    if (_hold != null) return _endLasso();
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
    if (_hold case final hold?) {
      _hold = null;
      if (hold is _Loop) live.showLoop(null);
      if (hold is _Grip) {
        _dropLift();
        hold.lift?.dispose();
      }
    }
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
    if (hasSelection) _select(const <int>[]);
    final place = placing;
    _show(place == null ? strokes : strokes.map(place).toList());
    notifyListeners();
  }

  void _commit(List<InkStroke> before, List<InkStroke> after, {List<int> select = const <int>[]}) {
    after = anchoring?.call(after) ?? after;
    _history.push(InkEdit.between(before, after));
    if (!identical(after, _document.value.strokes)) _show(after);
    if (hasSelection || select.isNotEmpty) _select(select);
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

/// What a hand with the lasso is doing.
sealed class _Hold {}

/// Drawing a loop.
class _Loop extends _Hold {
  _Loop(Offset from) : points = <Offset>[from];

  final List<Offset> points;
}

/// Moving the chosen strokes, or with a [pivot] resizing them.
class _Grip extends _Hold {
  _Grip(this.from, this.pivot, this.corner);

  final Offset from;
  final Offset? pivot;
  final Offset corner;
  InkLift? lift;
}
