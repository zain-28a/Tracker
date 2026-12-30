/// The version of a record: which of two copies is the later one.
///
/// It is made of the instant of the change in milliseconds, a counter and the
/// name of the device. A change always takes a version **after** the one it was
/// made on, whatever the clock says, so a device whose clock runs behind still
/// supersedes the copy it has edited. Only copies that were changed apart from
/// each other are compared by their clocks.
///
/// Every device orders the same versions the same way: by instant, counter,
/// device, and last a purged one after the version it was purged from.
class RecordVersion implements Comparable<RecordVersion> {
  const RecordVersion._(this.millis, this.counter, this.device, {this.isPurge = false});

  /// Reads what [toString] wrote. Throws a [FormatException].
  factory RecordVersion.parse(String text) {
    final match = _form.firstMatch(text);
    if (match == null) throw FormatException('Not a record version', text);
    return RecordVersion._(
      int.parse(match[1]!),
      int.parse(match[2]!),
      match[3]!,
      isPurge: match[4]!.isNotEmpty,
    );
  }

  /// The version of a change made [at] an instant on [device] to a record that
  /// was at [previous], or that is new.
  factory RecordVersion.after(
    RecordVersion? previous, {
    required DateTime at,
    required String device,
  }) {
    final millis = at.millisecondsSinceEpoch.clamp(0, _maxMillis);
    if (previous == null || millis > previous.millis) return RecordVersion._(millis, 0, device);
    return previous.counter < _maxCounter
        ? RecordVersion._(previous.millis, previous.counter + 1, device)
        : RecordVersion._(previous.millis + 1, 0, device);
  }

  static final RegExp _form = RegExp(r'^(\d{15})-(\d{5})-([0-9a-z]+)(~?)$');
  static const int _maxCounter = 99999;
  static const int _maxMillis = 99999999999999;

  /// The instant of the change, in milliseconds since 1970.
  final int millis;

  /// Tells changes apart that fall on the same instant.
  final int counter;

  /// The device that made the change.
  final String device;

  /// Whether the record was cleared out in this version, not changed: it was in
  /// "recently deleted" for 30 days, or belonged to something that was.
  final bool isPurge;

  /// The same version once the record is cleared out. It comes after this one
  /// and before every later change, so clearing out never beats a restore.
  RecordVersion get purged => RecordVersion._(millis, counter, device, isPurge: true);

  /// The version this one was before it was cleared out.
  RecordVersion get unpurged => RecordVersion._(millis, counter, device);

  /// Whether this is the later one.
  bool operator >(RecordVersion other) => compareTo(other) > 0;

  @override
  int compareTo(RecordVersion other) {
    final byTime = millis.compareTo(other.millis);
    if (byTime != 0) return byTime;
    final byCounter = counter.compareTo(other.counter);
    if (byCounter != 0) return byCounter;
    final byDevice = device.compareTo(other.device);
    return byDevice != 0 ? byDevice : (isPurge ? 1 : 0) - (other.isPurge ? 1 : 0);
  }

  @override
  bool operator ==(Object other) => other is RecordVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(millis, counter, device, isPurge);

  @override
  String toString() =>
      '${'$millis'.padLeft(15, '0')}-${'$counter'.padLeft(5, '0')}-$device${isPurge ? '~' : ''}';
}
