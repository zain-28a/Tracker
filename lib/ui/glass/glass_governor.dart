/// Watches how long frames take while glass is on screen and says when the
/// device cannot keep up.
///
/// It only ever asks for a cheaper tier. A frame counts as missed when its
/// raster time is over the display's budget: that is the thread glass costs.
/// It trips after [windowsToTrip] windows in a row in which more than
/// [missedShare] of the frames were missed, so a single hitch (a shader
/// compiling, a photo decoding) changes nothing.
class GlassGovernor {
  /// Creates a governor.
  GlassGovernor({
    this.warmUpFrames = 60,
    this.windowFrames = 120,
    this.windowsToTrip = 2,
    this.missedShare = 0.25,
  });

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
    if (raster > budget) _missed++;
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
