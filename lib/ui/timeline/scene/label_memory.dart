/// What the last frame showed, so that text neither jumps nor pops.
///
/// Positions are sticky: a label keeps its place until it has faded out there
/// by running out of room. New labels fade in over a moment. What is there is
/// laid out before what is new, so nothing new pushes a label away.
class LabelMemory {
  /// Creates an empty memory. Labels take [fadeSeconds] to appear.
  LabelMemory({this.fadeSeconds = 0.15});

  /// How long a new label takes to appear. 0 shows it at once.
  double fadeSeconds;

  Map<String, (int, double)> _before = {};
  Map<String, (int, double)> _now = {};
  double _step = 0;
  double? _lastTime;
  bool _first = true;
  bool _settling = false;

  /// Starts a frame at [seconds] on any steady clock.
  void begin(double seconds) {
    _first = _lastTime == null;
    final elapsed = _first ? 0.0 : (seconds - _lastTime!).clamp(0.0, 0.1);
    _step = fadeSeconds <= 0 ? 1 : elapsed / fadeSeconds;
    _lastTime = seconds;
    _before = _now;
    _now = {};
    _settling = false;
  }

  /// The key of the label on the branch of [id]. The same task may have a pendant
  /// at the same time, while one gives way to the other.
  static String branchKey(String id) => 'branch:$id';

  /// The key of the label on the branch that overdue tasks are folded into.
  static const String foldKey = 'fold';

  /// The key of the name of the selected item in the caption row.
  static const String captionKey = 'caption';

  /// The key of the pill back to now.
  static const String pillKey = 'pill';

  /// The slot [id] had in the last frame.
  int? slotOf(String id) => _before[id]?.$1;

  /// Notes that [id] is shown in [slot] and returns how far it has appeared,
  /// 0 to 1. A change of slot starts over.
  double show(String id, int slot) {
    final before = _before[id];
    final value = _first
        ? 1.0
        : before == null || before.$1 != slot
        ? _step.clamp(0.0, 1.0)
        : (before.$2 + _step).clamp(0.0, 1.0);
    if (value < 1) _settling = true;
    _now[id] = (slot, value);
    return value;
  }

  /// Whether something is still appearing and another frame is needed.
  bool get isSettling => _settling;

  /// Forgets everything; the next frame shows its labels at once.
  void reset() {
    _before = {};
    _now = {};
    _lastTime = null;
  }
}
