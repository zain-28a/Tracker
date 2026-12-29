import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Where the tabs of the bottom bar stand for a live position of the pages.
///
/// Plain arithmetic: the open tab takes a larger share of its side and its
/// neighbours give way.
@immutable
class ShellTabLayout {
  /// Lays out [count] tabs in a bar [width] wide, [leading] of them before the
  /// cradle; by default half on each side.
  const ShellTabLayout({required this.count, required this.width, int? leading})
    : leading = leading ?? count ~/ 2;

  /// How many tabs there are.
  final int count;

  /// How many stand to the left of the cradle.
  final int leading;

  /// The width of the bar.
  final double width;

  /// The room between the tabs and the round ends of the bar.
  static const double edge = 6;

  /// The room left free for the cradle.
  static const double centerGap = 90;

  /// How much more than an idle tab the open one takes.
  static const double _extra = 0.46;

  /// The places a side has. A side with fewer tabs keeps the others' size and
  /// stands in the middle of its room.
  int get _places => math.max(leading, count - leading);

  double get _side => (width - centerGap - edge * 2) / 2;

  /// The width of a tab's touch target, the same for all.
  double get touchWidth => _side / _places;

  /// The tabs on the side of tab [index]: the first, and the one after the last.
  (int, int) _sideOf(int index) => index < leading ? (0, leading) : (leading, count);

  /// How open tab [index] is at [position], 0 to 1.
  static double litOf(int index, double position) => (1 - (position - index).abs()).clamp(0.0, 1.0);

  static double _weight(int index, double position) => 1 + _extra * litOf(index, position);

  /// The width tab [index] takes at [position].
  double widthOf(int index, double position) {
    final (first, end) = _sideOf(index);
    var sum = _places - (end - first) + 0.0;
    for (var i = first; i < end; i++) {
      sum += _weight(i, position);
    }
    return _side * _weight(index, position) / sum;
  }

  /// The width of a tab while its neighbour is open: the least it ever has.
  double get narrowest => _side / (_places + _extra);

  /// The centre of tab [index] at [position], from the left of the bar.
  double centerOf(int index, double position) {
    final (first, end) = _sideOf(index);
    var before = 0.0, all = 0.0;
    for (var i = first; i < end; i++) {
      final width = widthOf(i, position);
      if (i < index) before += width;
      all += width;
    }
    final left = first == 0 ? edge : width - edge - _side;
    return left + (_side - all) / 2 + before + widthOf(index, position) / 2;
  }

  /// The centre and width of the mark of the open tab at [position]. Between
  /// two tabs it is between the places they have when open.
  ({double center, double width}) markAt(double position) {
    final at = position.clamp(0.0, count - 1.0);
    final from = at.floor(), to = at.ceil();
    final t = at - from;
    double mix(double a, double b) => a + (b - a) * t;
    return (
      center: mix(centerOf(from, from.toDouble()), centerOf(to, to.toDouble())),
      width: mix(widthOf(from, from.toDouble()), widthOf(to, to.toDouble())),
    );
  }

  /// The live position at which the mark is centred on [x]: [markAt] turned
  /// round.
  double positionAt(double x) {
    var before = markAt(0).center;
    if (x <= before) return 0;
    for (var i = 1; i < count; i++) {
      final here = markAt(i.toDouble()).center;
      if (x < here) return i - 1 + (x - before) / (here - before);
      before = here;
    }
    return count - 1.0;
  }

  /// How far the mark moves per page at [position], in pixels.
  double pace(double position) {
    final from = position.clamp(0.0, count - 1.0).floor().clamp(0, count - 2);
    return markAt(from + 1.0).center - markAt(from.toDouble()).center;
  }

  @override
  bool operator ==(Object other) =>
      other is ShellTabLayout &&
      other.count == count &&
      other.leading == leading &&
      other.width == width;

  @override
  int get hashCode => Object.hash(count, leading, width);
}
