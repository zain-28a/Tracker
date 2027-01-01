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

  final List<PendantPlace> _placed = [];

  /// The space kept between two bodies in a row. Between a stem and a body it is
  /// half of it.
  static const double gap = 10;

  /// Below this part of [gap] a body has no place any more.
  static const double _least = 0.4;

  /// Finds a row for a body from [left] to [right] hanging from [stemX], and
  /// takes it. Tries [preferred] first, then from the thread down. Returns
  /// null when nothing is free.
  ///
  /// A new body needs the whole [gap]. One that stays in its [preferred] row may
  /// come closer, and [PendantPlace.room] tells how close: it fades out with it
  /// instead of leaving at once.
  PendantPlace? place({
    required double stemX,
    required double left,
    required double right,
    int? preferred,
  }) {
    PendantPlace take(int row, double room) {
      final place = PendantPlace._(row, room, stemX, left, right);
      _placed.add(place);
      return place;
    }

    if (preferred != null && preferred >= 0 && preferred < rows) {
      final room = _roomIn(preferred, stemX, left, right);
      if (room > 0) return take(preferred, room);
    }
    for (var row = 0; row < rows; row++) {
      if (_roomIn(row, stemX, left, right) >= 1) return take(row, 1);
    }
    return null;
  }

  /// Moves the text of [place] to the right by [wanted], or as far as the next
  /// body and the stems that pass by allow. Returns how far.
  double slide(PendantPlace place, double wanted) {
    var shift = wanted;
    for (final other in _placed) {
      if (identical(other, place)) continue;
      if (other.row == place.row && other.left >= place.right) {
        shift = math.min(shift, other.left - gap - place.right);
      } else if (other.row > place.row && other.stemX >= place.right) {
        shift = math.min(shift, other.stemX - gap / 2 - place.right);
      }
    }
    return place._shift = math.max(0, shift);
  }

  /// How well a body fits: 1 with the whole gap on every side, 0 for no place.
  double _roomIn(int row, double stemX, double left, double right) {
    var room = 1.0;
    void keep(double distance, double whole) {
      final part = (distance / whole - _least) / (1 - _least);
      if (part < room) room = part;
    }

    for (final other in _placed) {
      if (other.row == row) {
        keep(math.max(other.left - right, left - other.reach), gap);
      }
      // Pendants that hang from the same instant share one stem.
      if ((other.stemX - stemX).abs() < 0.5 && math.min(left, other.left) >= stemX) continue;
      if (other.row < row) keep(math.max(other.left - stemX, stemX - other.reach), gap / 2);
      if (other.row > row) keep(math.max(left - other.stemX, other.stemX - right), gap / 2);
      if (room <= 0) return 0;
    }
    return room;
  }
}

/// Where a pendant hangs.
class PendantPlace {
  PendantPlace._(this.row, this.room, this.stemX, this.left, this.right);

  /// The row, 0 next to the thread.
  final int row;

  /// How much of the gap around it is left, 0 to 1.
  final double room;

  /// The stem and the ends of the body before it slid.
  final double stemX, left, right;

  double _shift = 0;

  /// The right end of the body where it is now.
  double get reach => right + _shift;
}
