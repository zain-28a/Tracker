/// Watches how long frames take while glass is on screen and says when the
/// device truly cannot cope.
///
/// It only ever asks for a cheaper tier, and it is slow to do so (owner
/// decision 50). A frame counts as missed when its raster time, the thread
/// glass costs, is really slow: over one and a half times the display's budget
/// **and** over [slowRaster]. The display's budget alone would be too strict: a
/// 120 Hz phone that draws glass at 60 to 90 frames a second looks fine and
/// keeps it. The governor trips after [windowsToTrip] windows in a row in which
/// more than [missedShare] of the frames were missed: with the defaults, 900
/// frames after a warm-up of 240, most of them slow.
class GlassGovernor {
  /// Creates a governor.
  GlassGovernor({
    this.warmUpFrames = 240,
    this.windowFrames = 180,
    this.windowsToTrip = 5,
    this.missedShare = 0.5,
  });

  /// No frame faster than this is ever a miss, whatever the display's rate:
  /// it still makes 50 frames a second.
  static const Duration slowRaster = Duration(milliseconds: 20);

  /// Whether a frame that took [raster] on a display with [budget] per frame is
  /// a miss.
  static bool isMiss({required Duration raster, required Duration budget}) =>
      raster > slowRaster && raster > budget * 1.5;

  /// Frames ignored at first and after each step, while caches fill.
  final int warmUpFrames;

  /// Frames judged together.
  final int windowFrames;

  /// Bad windows in a row before it trips.
  final int windowsToTrip;

  /// The share of missed frames that makes a window bad.
  final double missedShare;

  late int _warmUpLeft = warmUpFrames;
  int _frames = 0;
  int _missed = 0;
  int _badWindows = 0;

  /// Adds one frame. Returns true when the glass should step down now; the
  /// governor then starts over with a fresh warm-up.
  bool addFrame({required Duration raster, required Duration budget}) {
    if (_warmUpLeft > 0) {
      _warmUpLeft--;
      return false;
    }
    _frames++;
    if (isMiss(raster: raster, budget: budget)) _missed++;
    if (_frames < windowFrames) return false;
    final bad = _missed > windowFrames * missedShare;
    _frames = 0;
    _missed = 0;
    _badWindows = bad ? _badWindows + 1 : 0;
    if (_badWindows < windowsToTrip) return false;
    reset();
    return true;
  }

  /// Forgets everything measured so far.
  void reset() {
    _warmUpLeft = warmUpFrames;
    _frames = 0;
    _missed = 0;
    _badWindows = 0;
  }
}
