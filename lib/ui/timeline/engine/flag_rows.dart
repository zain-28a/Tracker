import 'dart:math' as math;

/// The rows under the thread where flags hang.
///
/// A flag is a pole that drops from the thread at one instant and a body
/// (text and a bar for its length) that extends to the right of the pole at
/// one row. A flag gets a row only when its body meets no other body there,
/// its pole passes no body on the way down, and no longer pole passes
/// through its own body. So no pole ever crosses text.
class FlagRows {
  /// Offers [rows] rows.
  FlagRows(this.rows);

  /// How many rows there are.
  final int rows;

  final List<_Flag> _placed = [];

  /// The space kept between two bodies in a row, and between a pole and a
  /// body.
  static const double gap = 10;

  /// Finds a row for a body from [left] to [right] hanging from [poleX], and
  /// takes it. Tries [preferred] first, then from the thread down. Returns
  /// null when nothing is free.
  int? place({required double poleX, required double left, required double right, int? preferred}) {
    if (preferred != null &&
        preferred >= 0 &&
        preferred < rows &&
        _isFree(preferred, poleX, left, right)) {
      _placed.add(_Flag(preferred, poleX, left, right));
      return preferred;
    }
    for (var row = 0; row < rows; row++) {
      if (_isFree(row, poleX, left, right)) {
        _placed.add(_Flag(row, poleX, left, right));
        return row;
      }
    }
    return null;
  }

  bool _isFree(int row, double poleX, double left, double right) {
    for (final other in _placed) {
      if (other.row == row && left < other.right + gap && other.left < right + gap) return false;
      // Flags that hang from the same instant share one pole.
      if ((other.poleX - poleX).abs() < 0.5 && math.min(left, other.left) >= poleX) continue;
      if (other.row < row && poleX > other.left - gap / 2 && poleX < other.right + gap / 2) {
        return false;
      }
      if (other.row > row && other.poleX > left - gap / 2 && other.poleX < right + gap / 2) {
        return false;
      }
    }
    return true;
  }
}

class _Flag {
  const _Flag(this.row, this.poleX, this.left, this.right);
  final int row;
  final double poleX, left, right;
}
