import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'ink_history.dart';
import 'ink_outline.dart';
import 'ink_stroke.dart';
import 'ink_style.dart';
import 'ink_viewport.dart';

/// Keeps outlines of finished strokes, dropping those used longest ago.
class InkOutlineCache {
  /// Creates a cache for outlines of up to [maxPoints] stroke points in all.
  InkOutlineCache({this.maxPoints = 60000});

  /// The bound, counted in stroke points.
  final int maxPoints;

  final LinkedHashMap<InkStroke, Path> _paths = LinkedHashMap<InkStroke, Path>.identity();
  int _points = 0;

  /// How many outlines are held.
  int get length => _paths.length;

  /// The outline of [stroke], in page units.
  Path of(InkStroke stroke) {
    final known = _paths.remove(stroke);
    if (known != null) return _paths[stroke] = known;
    final path = _paths[stroke] = stroke.buildOutline();
    _points += stroke.length;
    while (_points > maxPoints && _paths.length > 1) {
      forget(_paths.keys.first);
    }
    return path;
  }

  /// Drops the outline of [stroke].
  void forget(InkStroke stroke) {
    if (_paths.remove(stroke) != null) _points -= stroke.length;
  }

  /// Drops everything.
  void clear() {
    _paths.clear();
    _points = 0;
  }
}

typedef _TileKey = (int level, int column, int row);

/// Draws finished strokes from pictures of parts of the page.
///
/// The page is cut into square tiles, each drawn once into a picture at the
/// sharpness the zoom calls for and then only copied, so a full page costs a
/// frame no more than an empty one. Pictures are made a few per frame; until
/// a tile has its own, its strokes are drawn directly, so nothing is ever
/// missing. Tiles used longest ago are dropped to stay under [maxBytes].
class InkTileCache {
  /// Creates an empty cache.
  InkTileCache({this.maxBytes = 64 << 20, this.buildsPerPaint = 4})
    : assert(maxBytes >= bytesPerTile),
      assert(buildsPerPaint > 0);

  /// The bound on the memory of all pictures.
  final int maxBytes;

  /// How many pictures one frame may make.
  final int buildsPerPaint;

  /// The side of a tile, in picture pixels.
  static const int tileSide = 512;

  /// A border shared with the neighbours, so that scaling a picture never
  /// reads past its edge and leaves a seam.
  static const int _border = 1;
  static const int _pictureSide = tileSide + 2 * _border;

  /// The memory of one picture.
  static const int bytesPerTile = _pictureSide * _pictureSide * 4;

  final InkOutlineCache _outlines = InkOutlineCache();

  // Null marks a tile known to be empty, which costs nothing.
  final LinkedHashMap<_TileKey, ui.Image?> _tiles = LinkedHashMap<_TileKey, ui.Image?>();
  List<InkStroke> _strokes = const <InkStroke>[];
  double _baseScale = 0;
  int _level = 0;
  int _pictures = 0;

  /// The memory held by pictures now.
  int get bytes => _pictures * bytesPerTile;

  /// How many outlines are held; for tests.
  @visibleForTesting
  int get outlineCount => _outlines.length;

  /// Makes [strokes] the content, dropping only the tiles that change.
  void update(List<InkStroke> strokes) {
    if (identical(strokes, _strokes)) return;
    final touched = InkEdit.between(_strokes, strokes).touched;
    final kept = Set<InkStroke>.identity()..addAll(strokes);
    final areas = <Rect>[];
    for (final stroke in touched) {
      areas.add(stroke.paintBounds);
      if (!kept.contains(stroke)) _outlines.forget(stroke);
    }
    _strokes = strokes;
    if (areas.isEmpty) return;
    for (final key in _tiles.keys.toList()) {
      final tile = _tileRect(key).inflate(_reach(key.$1));
      if (areas.any(tile.overlaps)) _drop(key);
    }
  }

  /// Paints the visible strokes on [canvas], whose origin is the page's top
  /// left corner shifted by [offset]. Returns false when some tiles still
  /// await their picture and another frame should follow.
  bool paint(
    Canvas canvas, {
    required InkViewport viewport,
    required Offset offset,
    required double devicePixelRatio,
  }) {
    if (_strokes.isEmpty || viewport.view.isEmpty) return true;
    final baseScale = viewport.fitScale * devicePixelRatio;
    if (baseScale != _baseScale) {
      clearPictures();
      _baseScale = baseScale;
    }
    final scale = viewport.scale;
    final visible = (-offset / scale & viewport.view / scale).intersect(
      Offset.zero & viewport.page,
    );
    if (visible.isEmpty) return true;
    _chooseLevel(viewport.zoom, visible, moving: viewport.isMoving);

    final side = tileSide / _scaleOf(_level);
    final firstColumn = (visible.left / side).floor(), lastColumn = _last(visible.right / side);
    final firstRow = (visible.top / side).floor(), lastRow = _last(visible.bottom / side);
    double snap(double value) => (value * devicePixelRatio).round() / devicePixelRatio;
    var builds = 0;
    var complete = true;
    for (var row = firstRow; row <= lastRow; row++) {
      for (var column = firstColumn; column <= lastColumn; column++) {
        final key = (_level, column, row);
        // Neighbours round a shared edge alike, so they meet exactly.
        final target = Rect.fromLTRB(
          snap(column * side * scale + offset.dx),
          snap(row * side * scale + offset.dy),
          snap((column + 1) * side * scale + offset.dx),
          snap((row + 1) * side * scale + offset.dy),
        );
        if (!_tiles.containsKey(key)) {
          if (builds >= buildsPerPaint) {
            complete = false;
            _paintDirectly(canvas, key, target, offset, scale);
            continue;
          }
          final picture = _build(key);
          if (picture != null) builds++;
          _store(key, picture);
        }
        final picture = _tiles.remove(key);
        _tiles[key] = picture;
        if (picture != null) canvas.drawImageRect(picture, _interior, target, _copy);
      }
    }
    return complete;
  }

  /// Drops every picture; they are made again when needed.
  void clearPictures() {
    for (final picture in _tiles.values) {
      picture?.dispose();
    }
    _tiles.clear();
    _pictures = 0;
  }

  /// Drops everything the cache can make again.
  void clear() {
    clearPictures();
    _outlines.clear();
  }

  static final Rect _interior = Rect.fromLTWH(
    _border.toDouble(),
    _border.toDouble(),
    tileSide.toDouble(),
    tileSide.toDouble(),
  );

  static final Paint _copy = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.low;

  /// Pictures come at sharpness levels a factor of the square root of two
  /// apart; level 0 is exact at zoom 1.
  double _scaleOf(int level) => _baseScale * math.pow(2, level / 2);

  double _reach(int level) => (_border + 1) / _scaleOf(level);

  Rect _tileRect(_TileKey key) {
    final side = tileSide / _scaleOf(key.$1);
    return Rect.fromLTWH(key.$2 * side, key.$3 * side, side, side);
  }

  static int _last(double edge) => math.max(0, edge.ceil() - 1);

  void _chooseLevel(double zoom, Rect visible, {required bool moving}) {
    // In motion the present level is kept while it is near enough, so that a
    // pinch copies pictures instead of making new ones.
    final present = math.pow(2, _level / 2) / zoom;
    if (!(moving && present >= 0.5 && present <= 2)) {
      _level = (2 * math.log(zoom) / math.ln2 - 0.02).ceil();
    }
    // A very large canvas gives up some sharpness rather than the bound.
    while (_countAt(_level, visible) * bytesPerTile > maxBytes && _level > -12) {
      _level--;
    }
  }

  int _countAt(int level, Rect visible) {
    final side = tileSide / _scaleOf(level);
    final columns = _last(visible.right / side) - (visible.left / side).floor() + 1;
    final rows = _last(visible.bottom / side) - (visible.top / side).floor() + 1;
    return columns * rows;
  }

  ui.Image? _build(_TileKey key) {
    final area = _tileRect(key).inflate(_reach(key.$1));
    final strokes = _strokes.where((stroke) => area.overlaps(stroke.paintBounds)).toList();
    if (strokes.isEmpty) return null;
    final scale = _scaleOf(key.$1);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..translate(_border - key.$2 * tileSide.toDouble(), _border - key.$3 * tileSide.toDouble())
      ..scale(scale);
    _paintStrokes(canvas, strokes);
    final recording = recorder.endRecording();
    final picture = recording.toImageSync(_pictureSide, _pictureSide);
    recording.dispose();
    return picture;
  }

  void _paintDirectly(Canvas canvas, _TileKey key, Rect target, Offset offset, double scale) {
    final area = _tileRect(key);
    canvas
      ..save()
      ..clipRect(target, doAntiAlias: false)
      ..translate(offset.dx, offset.dy)
      ..scale(scale);
    _paintStrokes(canvas, _strokes.where((stroke) => area.overlaps(stroke.paintBounds)));
    canvas.restore();
  }

  void _paintStrokes(Canvas canvas, Iterable<InkStroke> strokes) {
    for (final stroke in strokes) {
      canvas.drawPath(_outlines.of(stroke), InkStyle.paintOf(stroke.brush, stroke.color));
    }
  }

  void _store(_TileKey key, ui.Image? picture) {
    _tiles[key] = picture;
    if (picture == null) return;
    _pictures++;
    if (bytes <= maxBytes) return;
    // Oldest first. The tiles in view fit the bound and were used last.
    for (final old in _tiles.keys.toList()) {
      if (bytes <= maxBytes) break;
      if (_tiles[old] != null && old != key) _drop(old);
    }
  }

  void _drop(_TileKey key) {
    final picture = _tiles.remove(key);
    if (picture == null) return;
    picture.dispose();
    _pictures--;
  }
}
