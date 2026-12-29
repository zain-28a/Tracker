import 'dart:math' as math;

/// The rows under the thread where pendants hang.
///
/// A pendant is a stem that drops from the thread at one instant and a body
/// (text and a bar for its length) that extends to the right of the stem at
/// one row. A pendant gets a row only when its body meets no other body there,
/// its stem passes no body on the way down, and no longer stem passes
/// through its own body. So no stem ever crosses text.
class PendantRows {
  /// Offers [rows] rows.
  PendantRows(this.rows);

  /// How many rows there are.
  final int rows;

  final List<_Pendant> _placed = [];

  /// The space kept between two bodies in a row, and between a stem and a
  /// body.
  static const double gap = 10;

  /// Finds a row for a body from [left] to [right] hanging from [stemX], and
  /// takes it. Tries [preferred] first, then from the thread down. Returns
  /// null when nothing is free.
  int? place({required double stemX, required double left, required double right, int? preferred}) {
    if (preferred != null &&
        preferred >= 0 &&
        preferred < rows &&
        _isFree(preferred, stemX, left, right)) {
      _placed.add(_Pendant(preferred, stemX, left, right));
      return preferred;
    }
    for (var row = 0; row < rows; row++) {
      if (_isFree(row, stemX, left, right)) {
        _placed.add(_Pendant(row, stemX, left, right));
        return row;
      }
    }
    return null;
  }

  bool _isFree(int row, double stemX, double left, double right) {
    for (final other in _placed) {
      if (other.row == row && left < other.right + gap && other.left < right + gap) return false;
      // Pendants that hang from the same instant share one stem.
      if ((other.stemX - stemX).abs() < 0.5 && math.min(left, other.left) >= stemX) continue;
      if (other.row < row && stemX > other.left - gap / 2 && stemX < other.right + gap / 2) {
        return false;
      }
      if (other.row > row && other.stemX > left - gap / 2 && other.stemX < right + gap / 2) {
        return false;
      }
    }
    return true;
  }
}

class _Pendant {
  const _Pendant(this.row, this.stemX, this.left, this.right);
  final int row;
  final double stemX, left, right;
}
