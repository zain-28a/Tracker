import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Which part of the page a canvas shows.
///
/// At zoom 1 the page's width fills the canvas. Gestures may pull the page a
/// little past its edges and the zoom past its limits, with growing
/// resistance; [settled] says where it belongs once let go.
class InkViewport extends ChangeNotifier {
  /// Creates a viewport for a page of size [page].
  InkViewport({required this._page, this.maxZoom = 6}) : assert(maxZoom >= 1);

  /// Creates the viewport of a sheet that something else scrolls: it always
  /// shows the page's whole width, and [place] tells where the page's top left
  /// corner is on the canvas at the moment.
  InkViewport.driven({required this._page, required Offset Function() this._place}) : maxZoom = 1;

  Offset Function()? _place;

  /// Whether the page is moved from outside.
  bool get isDriven => _place != null;

  /// The least zoom: the whole width of the page.
  static const double minZoom = 1;

  /// The greatest zoom.
  final double maxZoom;

  /// The resistance past an edge, the value scrolling uses.
  static const double _resistance = 0.52;

  /// Past its limits the zoom follows this root of the excess ratio.
  static const double _zoomResistance = 3;

  Size _page;
  Size _view = Size.zero;
  double _zoom = 1;
  Offset _offset = Offset.zero;
  bool _isMoving = false;

  // The gesture under way: the page point held, and the zoom it began at.
  Offset _held = Offset.zero;
  double _startZoom = 1;

  /// The size of the page in its own units.
  Size get page => _page;
  set page(Size value) {
    if (value == _page) return;
    _page = value;
    _offset = settled.offset;
    notifyListeners();
  }

  /// The size of the canvas in pixels; zero before its first layout.
  Size get view => _view;

  /// The magnification, 1 when the page's width fits.
  double get zoom => _zoom;

  /// Where the page's top left corner is on the canvas.
  Offset get offset => _place?.call() ?? _offset;

  /// Pixels per page unit.
  double get scale => fitScale * _zoom;

  /// Pixels per page unit at zoom 1.
  double get fitScale => _view.width > 0 ? _view.width / _page.width : 1;

  /// Whether the page is moving, by hand or by momentum. Rendering trades a
  /// little sharpness for speed meanwhile.
  bool get isMoving => _isMoving;
  set isMoving(bool value) {
    if (value == _isMoving) return;
    _isMoving = value;
    notifyListeners();
  }

  /// Whether some of the page is out of view, so that moving it makes sense.
  bool get canPan {
    if (isDriven) return false;
    final size = _page * scale;
    return size.width > _view.width + 0.5 || size.height > _view.height + 0.5;
  }

  /// Turns a canvas position into a page position.
  Offset toPage(Offset position) => (position - offset) / scale;

  /// Turns a page position into a canvas position.
  Offset toView(Offset position) => position * scale + offset;

  /// Tells the viewport the canvas's size. Called during layout, so it does
  /// not notify; the canvas repaints itself then. The page point in the top
  /// left corner stays there.
  void layout(Size view) {
    if (view == _view) return;
    if (isDriven) {
      _view = view;
      return;
    }
    final corner = _view.isEmpty ? Offset.zero : toPage(Offset.zero);
    _view = view;
    _offset = -corner * scale;
    _offset = settled.offset;
  }

  /// Takes hold of the page at [focal], a canvas position.
  void beginGesture(Offset focal) {
    if (isDriven) return;
    final (:minimum, :maximum) = offsetRange(scale);
    // Undo the resistance first, so that catching a page that is past its
    // edge does not make it jump.
    final free = Offset(
      _unresist(_offset.dx, minimum.dx, maximum.dx, _view.width),
      _unresist(_offset.dy, minimum.dy, maximum.dy, _view.height),
    );
    _held = (focal - free) / scale;
    final within = _zoom.clamp(minZoom, maxZoom);
    _startZoom = within * math.pow(_zoom / within, _zoomResistance).toDouble();
    _isMoving = true;
  }

  /// Moves the held page point to [focal], magnified by [magnification]
  /// since the gesture began.
  void updateGesture(Offset focal, {double magnification = 1}) {
    if (isDriven) return;
    final wanted = _startZoom * magnification;
    if (magnification != 1) {
      final within = wanted.clamp(minZoom, maxZoom);
      _zoom = within * math.pow(wanted / within, 1 / _zoomResistance).toDouble();
    }
    final free = focal - _held * scale;
    final (:minimum, :maximum) = offsetRange(scale);
    _offset = Offset(
      _resist(free.dx, minimum.dx, maximum.dx, _view.width),
      _resist(free.dy, minimum.dy, maximum.dy, _view.height),
    );
    notifyListeners();
  }

  /// Sets zoom and offset outright, for an animation in flight.
  void moveTo(double zoom, Offset offset) {
    if (isDriven || zoom == _zoom && offset == _offset) return;
    _zoom = zoom;
    _offset = offset;
    notifyListeners();
  }

  /// Moves the page by [delta] pixels, stopping at its edges.
  void panBy(Offset delta) => moveTo(_zoom, _clampOffset(_offset + delta, scale));

  /// Magnifies by [factor] around [focal], within the limits.
  void zoomBy(double factor, Offset focal) {
    final target = targetFor(_zoom * factor, focal);
    moveTo(target.zoom, target.offset);
  }

  /// Returns to the top of the page at zoom 1.
  void reset() => moveTo(minZoom, _clampOffset(Offset.zero, fitScale * minZoom));

  /// Set by the canvas: moves the view to a place smoothly.
  void Function(double zoom, Offset offset)? glide;

  /// Goes to [zoom] around the middle of the canvas, smoothly when a canvas
  /// is showing the page. Zoom 1 shows the page's whole width again.
  void glideTo(double zoom) {
    final target = targetFor(zoom, _view.center(Offset.zero));
    (glide ?? moveTo)(target.zoom, target.offset);
  }

  /// Where the page belongs when magnified to [zoom] around [focal].
  ({double zoom, Offset offset}) targetFor(double zoom, Offset focal) {
    final within = zoom.clamp(minZoom, maxZoom);
    final target = fitScale * within;
    return (zoom: within, offset: _clampOffset(focal - toPage(focal) * target, target));
  }

  /// Where the page belongs from where it is, within all limits.
  ({double zoom, Offset offset}) get settled => isDriven
      ? (zoom: _zoom, offset: offset)
      : (
          zoom: _zoom.clamp(minZoom, maxZoom),
          offset: _clampOffset(_offset, fitScale * _zoom.clamp(minZoom, maxZoom)),
        );

  /// The offsets allowed at [scale]. A page smaller than the canvas is
  /// centred across and rests at the top.
  ({Offset minimum, Offset maximum}) offsetRange(double scale) {
    final spareWidth = _view.width - _page.width * scale;
    final spareHeight = _view.height - _page.height * scale;
    final centred = spareWidth > 0 ? spareWidth / 2 : 0.0;
    return (
      minimum: Offset(spareWidth > 0 ? centred : spareWidth, math.min(spareHeight, 0)),
      maximum: Offset(centred, 0),
    );
  }

  Offset _clampOffset(Offset offset, double scale) {
    final (:minimum, :maximum) = offsetRange(scale);
    return Offset(offset.dx.clamp(minimum.dx, maximum.dx), offset.dy.clamp(minimum.dy, maximum.dy));
  }

  static double _resist(double value, double minimum, double maximum, double extent) {
    final within = value.clamp(minimum, maximum);
    final past = value - within;
    if (past == 0 || extent <= 0) return within;
    final shown = (1 - 1 / (past.abs() * _resistance / extent + 1)) * extent;
    return within + shown * past.sign;
  }

  static double _unresist(double value, double minimum, double maximum, double extent) {
    final within = value.clamp(minimum, maximum);
    final past = value - within;
    if (past == 0 || extent <= 0) return within;
    final share = math.min(past.abs() / extent, 0.95);
    return within + extent / _resistance * (1 / (1 - share) - 1) * past.sign;
  }
}
