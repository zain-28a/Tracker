import 'package:flutter/widgets.dart';

/// What the scrolling content of a sheet asks of the sheet around it.
abstract interface class SheetDragTarget {
  /// Whether the sheet can still grow to a larger detent.
  bool get canGrow;

  /// Moves the sheet by [delta] pixels, positive upward.
  void dragBy(double delta);

  /// Lets go of the sheet at [velocity] pixels per second, positive upward.
  void endDrag(double velocity);
}

/// Scrolls the content of a sheet, and hands the drag to the sheet when the
/// content is at its top or the sheet can still grow. One finger movement can
/// so scroll back to the top and then pull the sheet down.
class SheetScrollController extends ScrollController {
  /// Creates a controller that shares its drags with [target].
  SheetScrollController(this.target);

  /// The sheet.
  final SheetDragTarget target;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _SheetScrollPosition(
    target: target,
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _SheetScrollPosition extends ScrollPositionWithSingleContext {
  _SheetScrollPosition({
    required this.target,
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  final SheetDragTarget target;

  bool get _hasOverflow => maxScrollExtent > minScrollExtent + 0.5;

  /// Whether the drag in progress has moved the sheet.
  bool _movedSheet = false;

  /// [delta] is the finger's movement: positive downward.
  bool _belongsToSheet(double delta) {
    if (!_hasOverflow) return true;
    if (delta < 0) return target.canGrow && pixels <= minScrollExtent;
    return pixels <= minScrollExtent;
  }

  @override
  void applyUserOffset(double delta) {
    if (_belongsToSheet(delta)) {
      _movedSheet = true;
      target.dragBy(-delta);
    } else {
      super.applyUserOffset(delta);
    }
  }

  @override
  void goBallistic(double velocity) {
    // Also called with no drag, whenever the content changes size.
    if (_movedSheet) {
      _movedSheet = false;
      target.endDrag(velocity);
      super.goBallistic(0);
    } else {
      super.goBallistic(velocity);
    }
  }
}
