import 'package:flutter/foundation.dart';

/// Where the tabs of the bottom bar stand for a live position of the pages.
///
/// Plain arithmetic: the open tab takes a larger share of its side and its
/// neighbours give way.
@immutable
class ShellTabLayout {
  /// Lays out [count] tabs, half on each side, in a bar [width] wide.
  const ShellTabLayout({required this.count, required this.width}) : assert(count % 2 == 0);

  /// How many tabs there are.
  final int count;

  /// The width of the bar.
  final double width;

  /// The room between the tabs and the round ends of the bar.
  static const double edge = 6;

  /// The room left free for the cradle.
  static const double centerGap = 90;

  /// How much more than an idle tab the open one takes.
  static const double _extra = 0.46;

  int get _half => count ~/ 2;

  double get _side => (width - centerGap - edge * 2) / 2;

  /// The width of a tab's touch target, the same for all.
  double get touchWidth => _side / _half;

  /// How open tab [index] is at [position], 0 to 1.
  static double litOf(int index, double position) => (1 - (position - index).abs()).clamp(0.0, 1.0);

  static double _weight(int index, double position) => 1 + _extra * litOf(index, position);

  /// The width tab [index] takes at [position].
  double widthOf(int index, double position) {
    final first = index < _half ? 0 : _half;
    var sum = 0.0;
    for (var i = first; i < first + _half; i++) {
      sum += _weight(i, position);
    }
    return _side * _weight(index, position) / sum;
  }

  /// The width of a tab while its neighbour is open: the least it ever has.
  double get narrowest => _side / (_half + _extra);

  /// The centre of tab [index] at [position], from the left of the bar.
  double centerOf(int index, double position) {
    final onRight = index >= _half;
    var x = onRight ? width - edge - _side : edge;
    for (var i = onRight ? _half : 0; i < index; i++) {
      x += widthOf(i, position);
    }
    return x + widthOf(index, position) / 2;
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

  @override
  bool operator ==(Object other) =>
      other is ShellTabLayout && other.count == count && other.width == width;

  @override
  int get hashCode => Object.hash(count, width);
}
