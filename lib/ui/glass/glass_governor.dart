/// Watches how long frames take while glass is on screen and says when the
/// device truly cannot cope.
///
/// It only ever asks for a cheaper tier, and it is slow to do so (owner
/// decision 50). It trips after [windowsToTrip] windows in a row in which more
/// than [missedShare] of the frames were missed. Two signals must agree for a
/// miss, see [isMiss].
///
/// Frames that say nothing about glass are left out: those after [settle] (a
/// page or a sheet has begun to move, or the app has just come back), single
/// frames over [hitch], and frames after a gap, when nothing was moving.
class GlassGovernor {
  /// Creates a governor.
  GlassGovernor({
    this.warmUpFrames = 240,
    this.windowFrames = 180,
    this.windowsToTrip = 8,
    this.missedShare = 0.6,
    this.settleFrames = 45,
  });

  /// Raster work this short is never a miss, whatever the display's rate: it
  /// still makes about 30 frames a second.
  static const Duration slowRaster = Duration(milliseconds: 32);

  /// A frame longer than this is a one-off (a shader compiling, a photo
  /// decoding), and a gap longer than this means nothing was animating.
  static const Duration hitch = Duration(milliseconds: 250);

  /// Whether a frame is a miss: its [raster] time, the thread glass costs, was
  /// really slow, and it also reached the screen really late, [interval] after
  /// the frame before it.
  ///
  /// The raster time alone can mislead. It includes waiting for the GPU and for
  /// a free buffer, which grows with nothing to blame but the display's rhythm.
  /// The interval alone can too: an animation may simply have paused.
  static bool isMiss({
    required Duration raster,
    required Duration interval,
    required Duration budget,
  }) => _isSlow(raster, budget) && _isSlow(interval, budget);

  static bool _isSlow(Duration time, Duration budget) => time > slowRaster && time > budget * 1.5;

  /// Frames ignored at first and after each step, while caches fill.
  final int warmUpFrames;

  /// Frames judged together.
  final int windowFrames;

  /// Bad windows in a row before it trips.
  final int windowsToTrip;

  /// The share of missed frames that makes a window bad.
  final double missedShare;

  /// Frames ignored after [settle].
  final int settleFrames;

  late int _ignored = warmUpFrames;
  int _frames = 0;
  int _missed = 0;
  int _badWindows = 0;

  /// Adds one frame, which came [interval] after the one before. Returns true
  /// when the glass should step down now; the governor then starts over with a
  /// fresh warm-up.
  bool addFrame({required Duration raster, required Duration interval, required Duration budget}) {
    if (_ignored > 0) {
      _ignored--;
      return false;
    }
    if (raster > hitch || interval > hitch) return false;
    _frames++;
    if (isMiss(raster: raster, interval: interval, budget: budget)) _missed++;
    if (_frames < windowFrames) return false;
    final bad = _missed > windowFrames * missedShare;
    _frames = 0;
    _missed = 0;
    _badWindows = bad ? _badWindows + 1 : 0;
    if (_badWindows < windowsToTrip) return false;
    reset();
    return true;
  }

  /// Ignores the next frames: something other than the glass is about to cost
  /// time.
  void settle() {
    if (_ignored < settleFrames) _ignored = settleFrames;
  }

  /// Forgets everything measured so far.
  void reset() {
    _ignored = warmUpFrames;
    _frames = 0;
    _missed = 0;
    _badWindows = 0;
  }
}
