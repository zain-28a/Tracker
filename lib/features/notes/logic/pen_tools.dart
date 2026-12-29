import 'package:flutter/foundation.dart';

import '../../../core/settings/note_settings.dart';
import '../../../ui/ink/ink.dart';

/// The tools of the pen, shared by every drawing of a note and kept from one
/// note to the next.
class PenTools extends ChangeNotifier {
  /// Takes the tools up as [settings] left them.
  PenTools(NoteSettings settings)
    : _stylusSeen = settings.stylusSeen,
      _fingerScrolls = settings.fingerScrolls,
      _penColor = settings.penColor ?? InkStyle.penPalette.first,
      _penWidth = settings.penWidth ?? InkStyle.penWidths[1],
      _highlighterColor = settings.highlighterColor ?? InkStyle.highlighterPalette.first,
      _highlighterWidth = settings.highlighterWidth ?? InkStyle.highlighterWidths[1],
      _erasesStrokes = settings.erasesStrokes,
      _eraserWidth = settings.eraserWidth ?? InkStyle.eraserWidths[1];

  InkTool _tool = InkTool.pen;
  bool _stylusSeen;
  bool? _fingerScrolls;
  int _penColor, _highlighterColor;
  double _penWidth, _highlighterWidth, _eraserWidth;
  bool _erasesStrokes;
  bool _drawing = false;

  /// The tool in hand.
  InkTool get tool => _tool;
  set tool(InkTool value) => _set(() => _tool = value);

  /// Whether a stylus was ever seen.
  bool get stylusSeen => _stylusSeen;

  /// Whether the note is being drawn on. Otherwise only a stylus draws.
  bool get isDrawing => _drawing;
  set isDrawing(bool value) => _set(() => _drawing = value);

  /// Whether a finger scrolls the note while drawing.
  bool get fingerScrolls => _fingerScrolls ?? _stylusSeen;
  set fingerScrolls(bool value) => _set(() => _fingerScrolls = value);

  /// Whether the eraser takes whole strokes.
  bool get erasesStrokes => _erasesStrokes;
  set erasesStrokes(bool value) => _set(() => _erasesStrokes = value);

  /// The colour of the tool in hand; the eraser and the lasso have none.
  int? get color => switch (_tool) {
    InkTool.pen => _penColor,
    InkTool.highlighter => _highlighterColor,
    InkTool.eraser || InkTool.lasso => null,
  };
  set color(int? value) => _set(() {
    if (value == null) return;
    if (_tool == InkTool.pen) _penColor = value;
    if (_tool == InkTool.highlighter) _highlighterColor = value;
  });

  /// The colours the tool in hand offers; the lasso's are for what it chose.
  List<int> get palette => switch (_tool) {
    InkTool.pen || InkTool.lasso => InkStyle.penPalette,
    InkTool.highlighter => InkStyle.highlighterPalette,
    InkTool.eraser => const <int>[],
  };

  /// The colour [tool] draws in.
  int? colorOf(InkTool tool) => switch (tool) {
    InkTool.pen => _penColor,
    InkTool.highlighter => _highlighterColor,
    InkTool.eraser || InkTool.lasso => null,
  };

  /// The width of the tool in hand.
  double get width => switch (_tool) {
    InkTool.pen => _penWidth,
    InkTool.highlighter => _highlighterWidth,
    InkTool.eraser => _eraserWidth,
    InkTool.lasso => 0,
  };
  set width(double value) => _set(
    () => switch (_tool) {
      InkTool.pen => _penWidth = value,
      InkTool.highlighter => _highlighterWidth = value,
      InkTool.eraser => _eraserWidth = value,
      InkTool.lasso => 0,
    },
  );

  /// The widths the tool in hand offers.
  List<double> get widths => switch (_tool) {
    InkTool.pen => InkStyle.penWidths,
    InkTool.highlighter => InkStyle.highlighterWidths,
    InkTool.eraser => InkStyle.eraserWidths,
    InkTool.lasso => const <double>[],
  };

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }

  /// Hands the tools to [ink].
  void applyTo(InkController ink) => ink
    ..tool = _tool
    ..penColor = _penColor
    ..penWidth = _penWidth
    ..highlighterColor = _highlighterColor
    ..highlighterWidth = _highlighterWidth
    ..eraserMode = _erasesStrokes ? InkEraserMode.stroke : InkEraserMode.partial
    ..eraserWidth = _eraserWidth
    ..stylusSeen = _stylusSeen
    ..fingerMode = !_drawing || fingerScrolls ? InkFingerMode.pan : InkFingerMode.draw;

  /// Learns from [ink] that a stylus was used.
  void learnFrom(InkController ink) {
    if (ink.stylusSeen && !_stylusSeen) _set(() => _stylusSeen = true);
  }

  /// The tools as they are left, over the library's part of [settings].
  NoteSettings store(NoteSettings settings) => NoteSettings(
    asList: settings.asList,
    sort: settings.sort,
    stylusSeen: _stylusSeen || settings.stylusSeen,
    fingerScrolls: _fingerScrolls,
    penColor: _penColor,
    penWidth: _penWidth,
    highlighterColor: _highlighterColor,
    highlighterWidth: _highlighterWidth,
    erasesStrokes: _erasesStrokes,
    eraserWidth: _eraserWidth,
  );
}
