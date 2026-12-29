import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'engine/detail_bands.dart';
import 'engine/timeline_viewport.dart';
import 'timeline_camera.dart';

/// Steers a `TimelineView` from the screen around it: a level control, a
/// search result, a card that closes.
///
/// It also holds the selection, so the screen can show a card for it and
/// clear it. Listeners hear about the selection, the level and the band, not
/// about every frame of a movement.
class TimelineController extends ChangeNotifier {
  /// Creates a controller, with [selectedId] selected from the start.
  TimelineController({this._selectedId});

  TimelineCamera? _camera;
  double Function()? _nowMs;
  bool Function(String id)? _reveal;
  String? _selectedId;
  TimelineLevel? _level;
  TimelineBand? _band;

  /// The selected item, or null.
  String? get selectedId => _selectedId;

  /// The level nearest to what is on screen, for a level control. Null until
  /// the view is laid out.
  TimelineLevel? get level => _level;

  /// The band of detail on screen. Null until the view is laid out.
  TimelineBand? get band => _band;

  /// The first and last instant on screen, or null before layout.
  (DateTime, DateTime)? get visibleRange {
    final viewport = _camera?.viewport;
    if (viewport == null) return null;
    return (_instant(viewport.startMs), _instant(viewport.endMs));
  }

  /// Selects the item with [id], or clears the selection with null. The view
  /// reports taps itself; this is for the screen.
  void select(String? id) {
    if (id == _selectedId) return;
    _selectedId = id;
    notifyListeners();
  }

  /// Brings the item with [id] into view, close enough to stand alone, and
  /// selects it. Returns false when there is no such item.
  bool reveal(String id) {
    final found = _reveal?.call(id) ?? false;
    if (found) select(id);
    return found;
  }

  /// Returns to the present at the same zoom.
  void goToNow() {
    final camera = _camera;
    if (camera == null) return;
    camera.flyTo(_atNow(camera.destination));
  }

  /// Moves [instant] to the middle, and to [level] when given.
  void goTo(DateTime instant, {TimelineLevel? level}) {
    final camera = _camera;
    if (camera == null) return;
    final at = camera.destination;
    camera.flyTo(
      TimelineViewport(
        centerMs: instant.millisecondsSinceEpoch.toDouble(),
        logScale: level?.logScaleFor(at.width) ?? at.logScale,
        width: at.width,
      ),
    );
  }

  /// Zooms to [level] about now when it is on screen, else about the middle.
  void goToLevel(TimelineLevel level) {
    final camera = _camera;
    if (camera == null) return;
    final from = camera.viewport;
    final nowX = from.xOf(_nowMs!());
    final log = level.logScaleFor(from.width);
    if (nowX < 0 || nowX > from.width) {
      camera.flyTo(from.placingAtScale(from.centerMs, from.width / 2, log));
    } else {
      camera.flyTo(_atNow(from.placingAtScale(_nowMs!(), nowX, log)));
    }
  }

  /// Zooms by [factor] about the middle: above 1 comes closer.
  void zoomBy(double factor) {
    final camera = _camera;
    if (camera == null) return;
    final at = camera.destination;
    camera.flyTo(at.zoomAbout(at.width / 2, math.log(factor)));
  }

  /// Where now rests across the width: a little right of the middle, because
  /// what happened is the larger part of the picture.
  static const double nowAnchor = 0.6;

  TimelineViewport _atNow(TimelineViewport viewport) =>
      viewport.placing(_nowMs!(), viewport.width * nowAnchor);

  /// Connects the view. Called by `TimelineView` only.
  void attach(
    TimelineCamera camera, {
    required double Function() nowMs,
    required bool Function(String id) reveal,
  }) {
    _camera = camera;
    _nowMs = nowMs;
    _reveal = reveal;
    camera.addListener(_onCamera);
    _level = TimelineLevel.nearest(camera.viewport);
    _band = camera.band;
  }

  /// Disconnects the view. Called by `TimelineView` only.
  void detach(TimelineCamera camera) {
    camera.removeListener(_onCamera);
    if (identical(_camera, camera)) {
      _camera = null;
      _nowMs = null;
      _reveal = null;
    }
  }

  void _onCamera() {
    final camera = _camera!;
    final level = TimelineLevel.nearest(camera.viewport);
    if (level == _level && camera.band == _band) return;
    _level = level;
    _band = camera.band;
    notifyListeners();
  }

  static DateTime _instant(double ms) => DateTime.fromMillisecondsSinceEpoch(ms.round());
}
