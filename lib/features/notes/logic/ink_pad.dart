import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';

import '../../../domain/models/json.dart';
import '../../../domain/notes/note_block.dart';
import '../../../ui/ink/ink.dart';
import '../paper/paper_look.dart';

/// Reads the stored picture of a whole drawing, if there is one.
typedef PagePictureReader = Future<ui.Image?> Function(String blockId, JsonMap drawing);

/// One drawing of an open note: its engine once it has been read, and what to
/// show until then.
class InkPad extends ChangeNotifier {
  /// Opens the drawing of [block]. A heavy one is read in steps, with the
  /// picture that [readPicture] finds in its place meanwhile.
  InkPad(InkBlock block, {PagePictureReader? readPicture})
    : id = block.id,
      _source = block.drawing {
    if (_source.isEmpty) {
      _adopt(InkDocument(pageHeight: leastHeight));
    } else if (InkRaster.isHeavy(_source)) {
      unawaited(_readInSteps(readPicture));
    } else {
      try {
        _adopt(InkDocument.fromJson(_source));
      } on ModelFormatException {
        _isUnreadable = true;
      }
    }
  }

  /// The id of the block.
  final String id;

  final JsonMap _source;
  InkController? _ink;
  ui.Image? _standIn;
  bool _isUnreadable = false;
  bool _disposed = false;

  /// Every height of a drawing is a multiple of this: of the distance of the
  /// lines and of the squares alike, so that what is printed on the sheet goes
  /// on unbroken below it.
  static const double heightStep = 96;

  /// The height of a new drawing.
  static const double leastHeight = heightStep * 6;

  /// Drawings do not grow beyond this. A new one follows below.
  static const double mostHeight = heightStep * 25;

  /// How near the end a stroke may come before the paper goes on.
  static const double _nearEnd = 200;

  /// The engine, or `null` until the drawing has been read.
  InkController? get ink => _ink;

  /// A picture of the drawing as it was stored.
  ui.Image? get standIn => _standIn;

  /// Whether the drawing was written by a version this one cannot read. It is
  /// kept as it is.
  bool get isUnreadable => _isUnreadable;

  /// The size of the drawing in sheet units.
  Size get size {
    final document = _ink?.document.value;
    if (document != null) return Size(document.pageWidth, document.pageHeight);
    double side(String key, double fallback) => switch (_source[key]) {
      final num side when side >= 1 => side.toDouble(),
      _ => fallback,
    };
    return Size(side('w', PaperLook.sheetUnits), side('h', leastHeight));
  }

  void _adopt(InkDocument document) => _ink = InkController(document: document);

  Future<void> _readInSteps(PagePictureReader? readPicture) async {
    unawaited(
      readPicture?.call(id, _source).then((picture) {
        if (picture == null) return;
        if (_disposed) return picture.dispose();
        _standIn = picture;
        notifyListeners();
      }),
    );
    try {
      final document = await InkRaster.read(_source);
      if (_disposed) return;
      _adopt(document);
    } on ModelFormatException {
      _isUnreadable = true;
    }
    if (!_disposed) notifyListeners();
  }

  /// Drops the stand-in once it no longer shows what is drawn.
  void dropStandIn() {
    final picture = _standIn;
    if (picture == null) return;
    _standIn = null;
    notifyListeners();
    // The frame being drawn may still show it.
    Timer(const Duration(milliseconds: 200), picture.dispose);
  }

  static double _rounded(double height) =>
      (height / heightStep).ceil().clamp(1, mostHeight ~/ heightStep) * heightStep;

  double get _inkBottom =>
      _ink!.document.value.strokes.fold(0, (most, stroke) => math.max(most, stroke.bottom));

  /// Makes room to write: at least [height] units.
  void growTo(double height) {
    final document = _ink?.document.value;
    if (document == null || document.pageHeight >= height) return;
    _ink!.setPageSize(document.pageWidth, math.max(_rounded(height), document.pageHeight));
  }

  /// Lets the paper go on when the last stroke came near its end. Returns true
  /// when it cannot grow further and another drawing should follow.
  bool growAfterStroke() {
    final document = _ink!.document.value;
    final last = document.strokes.lastOrNull;
    if (last == null || last.bottom < document.pageHeight - _nearEnd) return false;
    if (document.pageHeight >= mostHeight) return true;
    growTo(document.pageHeight + heightStep * 4);
    return false;
  }

  InkDocument? _encoded;
  JsonMap _json = const <String, Object?>{};

  /// The drawing to store: without the empty paper below the last stroke, and
  /// empty when nothing is drawn.
  JsonMap get drawing {
    final document = _ink?.document.value;
    if (document == null) return _source;
    if (identical(document, _encoded)) return _json;
    _encoded = document;
    if (document.isEmpty) return _json = const <String, Object?>{};
    final height = math.min(_rounded(_inkBottom + 12), document.pageHeight);
    return _json = document.copyWith(pageHeight: height).toJson();
  }

  @override
  void dispose() {
    _disposed = true;
    _ink?.dispose();
    _standIn?.dispose();
    super.dispose();
  }
}
