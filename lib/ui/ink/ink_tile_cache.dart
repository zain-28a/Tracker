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
///
/// Strokes that differ only in colour or in their height on the page share one
/// outline: text that grows moves the ink below it without a line of it being
/// worked out again.
class InkOutlineCache {
  /// Creates a cache for outlines of up to [maxPoints] stroke points in all.
  InkOutlineCache({this.maxPoints = 200000});

  /// The bound, counted in stroke points.
  final int maxPoints;

  // By shape: the outline, the height it was made at and its points.
  final LinkedHashMap<Object, (Path, double, int)> _paths =
      LinkedHashMap<Object, (Path, double, int)>.identity();
  int _points = 0;

  /// How many outlines are held.
  int get length => _paths.length;

  /// The outline of [stroke] and how far down it has to be moved, in page
  /// units.
  (Path, double) of(InkStroke stroke) {
    final shape = stroke.shape;
    final known = _paths.remove(shape);
    if (known != null) {
      _paths[shape] = known;
      return (known.$1, stroke.shift - known.$2);
    }
    final path = stroke.buildOutline();
    _paths[shape] = (path, stroke.shift, stroke.length);
    _points += stroke.length;
    while (_points > maxPoints && _paths.length > 1) {
      _forget(_paths.keys.first);
    }
    return (path, 0);
  }

  /// Whether the outline of [stroke] is held.
  bool has(InkStroke stroke) => _paths.containsKey(stroke.shape);

  /// Drops the outline of [stroke].
  void forget(InkStroke stroke) => _forget(stroke.shape);

  void _forget(Object shape) {
    final gone = _paths.remove(shape);
    if (gone != null) _points -= gone.$3;
  }

  /// Drops everything.
  void clear() {
    _paths.clear();
    _points = 0;
  }
}

typedef _TileKey = (int level, int column, int row);

/// What has changed on a tile since its picture was made: either strokes were
/// only put on top, or an area has to be drawn again.
class _Mend {
  final List<InkStroke> added = <InkStroke>[];
  Rect? area;

  void addOnTop(InkStroke stroke) {
    added.add(stroke);
    if (area != null) _cover(stroke.paintBounds);
  }

  void redraw(Iterable<Rect> areas) {
    if (area == null) added.map((stroke) => stroke.paintBounds).forEach(_cover);
    areas.forEach(_cover);
  }

  void _cover(Rect rect) => area = area?.expandToInclude(rect) ?? rect;
}

/// Draws finished strokes from pictures of parts of the page.
///
/// The page is cut into square tiles, each drawn once into a picture at the
/// sharpness the zoom calls for and then only copied, so a full page costs a
/// frame no more than an empty one. Pictures are made a few per frame; until
/// a tile has its own, its strokes are drawn directly.
///
/// The first sight of a very full page would cost far more than a frame: every
/// stroke's outline has to be worked out once. That work is shared out over
/// the frames that follow. Meanwhile a tile shows its part of the stand-in
/// picture, if there is one, or else comes in a moment later.
///
/// An edit mends the pictures it touches: a new stroke is drawn on
/// top, and after an erasure only the area around it is drawn again. Tiles used longest ago are dropped to stay under [maxBytes].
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

  /// How many stroke points one frame may work out outlines for, beyond which
  /// tiles wait for the next. Some six milliseconds on a phone.
  static const int pointsPerPaint = 16000;

  /// A border shared with the neighbours, so that scaling a picture never
  /// reads past its edge and leaves a seam.
  static const int _border = 1;
  static const int _pictureSide = tileSide + 2 * _border;

  /// The memory of one picture.
  static const int bytesPerTile = _pictureSide * _pictureSide * 4;

  final InkOutlineCache _outlines = InkOutlineCache();

  // Null marks a tile known to be empty, which costs nothing.
  final LinkedHashMap<_TileKey, ui.Image?> _tiles = LinkedHashMap<_TileKey, ui.Image?>();
  final Map<_TileKey, _Mend> _mends = <_TileKey, _Mend>{};
  List<InkStroke> _strokes = const <InkStroke>[];
  double _baseScale = 0;
  int _level = 0;
  int _pictures = 0;
  int _spent = 0;
  InkTone _tone = InkTone.dark;

  /// The paper the pictures are made for.
  InkTone get tone => _tone;
  set tone(InkTone value) {
    if (value == _tone) return;
    _tone = value;
    clearPictures();
  }

  /// The memory held by pictures now.
  int get bytes => _pictures * bytesPerTile;

  /// How many outlines are held; for tests.
  @visibleForTesting
  int get outlineCount => _outlines.length;

  /// How many times a stroke has been drawn, into a picture or directly; for
  /// tests of how much work an edit costs.
  @visibleForTesting
  int strokesDrawn = 0;

  /// Makes [strokes] the content, and notes what has to be mended.
  ///
  /// [within] is the part of the page, in page units, that holds every visible
  /// change, when the caller knows it to be smaller than the changed strokes:
  /// rubbing at one end of a long line leaves the rest of it as it was.
  void update(List<InkStroke> strokes, {Rect? within}) {
    if (identical(strokes, _strokes)) return;
    final edit = InkEdit.between(_strokes, strokes);
    final touched = edit.touched.toList();
    final onTop = edit.removed.isEmpty && edit.start == _strokes.length;
    if (!onTop) {
      final kept = Set<Object>.identity()..addAll(strokes.map((stroke) => stroke.shape));
      touched.where((stroke) => !kept.contains(stroke.shape)).forEach(_outlines.forget);
    }
    _strokes = strokes;
    if (touched.isEmpty) return;
    if (!onTop && within != null) {
      for (final key in _tiles.keys) {
        if (_tiles[key] == null || !_tileArea(key).overlaps(within)) continue;
        (_mends[key] ??= _Mend()).redraw(<Rect>[within]);
      }
      return;
    }
    for (final key in _tiles.keys.toList()) {
      final tile = _tileArea(key);
      final here = touched.where((stroke) => tile.overlaps(stroke.paintBounds));
      if (here.isEmpty) continue;
      if (_tiles[key] == null) {
        _drop(key);
        continue;
      }
      final mend = _mends[key] ??= _Mend();
      if (onTop) {
        here.forEach(mend.addOnTop);
      } else {
        mend.redraw(here.map((stroke) => stroke.paintBounds));
      }
    }
  }

  /// Paints the visible strokes on [canvas], whose origin is the page's top
  /// left corner shifted by [offset]. Returns false when some tiles still
  /// await their picture and another frame should follow. [standIn] is a
  /// picture of the whole page, shown where a tile's own is still to come.
  bool paint(
    Canvas canvas, {
    required InkViewport viewport,
    required Offset offset,
    required double devicePixelRatio,
    ui.Image? standIn,
  }) {
    _spent = 0;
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
          final ready = _prepare(key);
          if (!ready || builds >= buildsPerPaint) {
            complete = false;
            if (standIn != null) {
              _paintStandIn(canvas, key, target, standIn, viewport.page);
            } else if (ready) {
              _paintDirectly(canvas, key, target, offset, scale);
            }
            continue;
          }
          final picture = _build(key);
          if (picture != null) builds++;
          _store(key, picture);
        } else if (_mends.remove(key) case final mend?) {
          final picture = _mended(key, _tiles[key]!, mend);
          _drop(key);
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
    _mends.clear();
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

  static final Paint _replace = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none
    ..blendMode = BlendMode.src;

  /// Pictures come at sharpness levels a factor of the square root of two
  /// apart; level 0 is exact at zoom 1.
  double _scaleOf(int level) => _baseScale * math.pow(2, level / 2);

  double _reach(int level) => (_border + 1) / _scaleOf(level);

  Rect _tileRect(_TileKey key) {
    final side = tileSide / _scaleOf(key.$1);
    return Rect.fromLTWH(key.$2 * side, key.$3 * side, side, side);
  }

  /// What a tile's picture shows: the tile and its border.
  Rect _tileArea(_TileKey key) => _tileRect(key).inflate(_reach(key.$1));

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

  Iterable<InkStroke> _strokesIn(Rect area) =>
      _strokes.where((stroke) => area.overlaps(stroke.paintBounds));

  ui.Image? _build(_TileKey key) {
    final strokes = _strokesIn(_tileArea(key)).toList();
    if (strokes.isEmpty) return null;
    return _record((canvas) {
      _toPage(canvas, key);
      _paintStrokes(canvas, strokes);
    });
  }

  /// The picture of a tile after an edit, made from the [old] one.
  ui.Image? _mended(_TileKey key, ui.Image old, _Mend mend) {
    final area = mend.area;
    if (area != null && _strokesIn(_tileArea(key)).isEmpty) return null;
    return _record((canvas) {
      if (area == null) {
        canvas.drawImage(old, Offset.zero, _replace);
        _toPage(canvas, key);
        _paintStrokes(canvas, mend.added);
        return;
      }
      // Whole pixels, with one to spare for soft edges.
      final scale = _scaleOf(key.$1);
      final corner = _cornerOf(key);
      const picture = Rect.fromLTWH(0, 0, _pictureSide * 1.0, _pictureSide * 1.0);
      final fresh = Rect.fromLTRB(
        (area.left * scale + corner.dx).floorToDouble() - 1,
        (area.top * scale + corner.dy).floorToDouble() - 1,
        (area.right * scale + corner.dx).ceilToDouble() + 1,
        (area.bottom * scale + corner.dy).ceilToDouble() + 1,
      ).intersect(picture);
      canvas.save();
      _toPage(canvas, key);
      _paintStrokes(canvas, _strokesIn((fresh.topLeft - corner) / scale & fresh.size / scale));
      canvas.restore();
      // The old picture then covers what lies around the area. Clipping the
      // strokes to the area instead would alter their edges along its border.
      for (final around in <Rect>[
        Rect.fromLTRB(0, 0, picture.right, fresh.top),
        Rect.fromLTRB(0, fresh.bottom, picture.right, picture.bottom),
        Rect.fromLTRB(0, fresh.top, fresh.left, fresh.bottom),
        Rect.fromLTRB(fresh.right, fresh.top, picture.right, fresh.bottom),
      ]) {
        if (!around.isEmpty) canvas.drawImageRect(old, around, around, _replace);
      }
    });
  }

  /// Where the page's corner lies on the picture of a tile.
  static Offset _cornerOf(_TileKey key) =>
      Offset(_border - key.$2 * tileSide.toDouble(), _border - key.$3 * tileSide.toDouble());

  void _toPage(Canvas canvas, _TileKey key) {
    final corner = _cornerOf(key);
    canvas
      ..translate(corner.dx, corner.dy)
      ..scale(_scaleOf(key.$1));
  }

  /// Works out outlines for the tile at [key] as far as this frame's share of
  /// the work goes. Returns whether it has them all.
  bool _prepare(_TileKey key) {
    final strokes = _strokesIn(_tileArea(key));
    // More than can be held at once would never be ready.
    final points = strokes.fold(0, (sum, stroke) => sum + stroke.length);
    if (points > _outlines.maxPoints ~/ 2) return true;
    for (final stroke in strokes) {
      if (_outlines.has(stroke)) continue;
      if (_spent >= pointsPerPaint) return false;
      _outlines.of(stroke);
      _spent += stroke.length;
    }
    return true;
  }

  void _paintStandIn(Canvas canvas, _TileKey key, Rect target, ui.Image picture, Size page) {
    final tile = _tileRect(key);
    final x = picture.width / page.width, y = picture.height / page.height;
    canvas.drawImageRect(
      picture,
      Rect.fromLTRB(tile.left * x, tile.top * y, tile.right * x, tile.bottom * y),
      target,
      _copy,
    );
  }

  static ui.Image _record(void Function(Canvas canvas) paint) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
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
    _paintStrokes(canvas, _strokesIn(area));
    canvas.restore();
  }

  void _paintStrokes(Canvas canvas, Iterable<InkStroke> strokes) {
    for (final stroke in strokes) {
      strokesDrawn++;
      final (outline, down) = _outlines.of(stroke);
      final paint = InkStyle.paintOf(stroke.brush, stroke.color, _tone);
      if (down == 0) {
        canvas.drawPath(outline, paint);
      } else {
        canvas
          ..save()
          ..translate(0, down)
          ..drawPath(outline, paint)
          ..restore();
      }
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
    _mends.remove(key);
    final picture = _tiles.remove(key);
    if (picture == null) return;
    picture.dispose();
    _pictures--;
  }
}
