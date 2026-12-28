import 'package:flutter/gestures.dart';

/// Speaks for the canvas where gestures compete for a pointer.
///
/// The canvas works on raw events and needs no recogniser itself, but a list
/// around it would scroll under the pen. This one wins every pointer the
/// canvas [claims] at once, takes both fingers of a pinch, and otherwise
/// lets the surroundings have the pointer and reports it through [onLost].
class InkArenaRecognizer extends OneSequenceGestureRecognizer {
  /// Creates the recogniser.
  InkArenaRecognizer({required this.claims, required this.onLost});

  /// Whether the canvas uses a pointer. Asked just after it came down.
  final bool Function(int pointer) claims;

  /// Called when the surroundings won a pointer.
  final void Function(int pointer) onLost;

  final Set<int> _open = <int>{};
  final Set<int> _won = <int>{};

  /// A trackpad gesture is a pinch once it scales by more than this.
  static const double pinchThreshold = 0.02;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _enter(event.pointer);
  }

  @override
  void addAllowedPointerPanZoom(PointerPanZoomStartEvent event) {
    super.addAllowedPointerPanZoom(event);
    startTrackingPointer(event.pointer, event.transform);
    _enter(event.pointer);
  }

  void _enter(int pointer) {
    _open.add(pointer);
    // Claiming one finger of a pinch claims the other, which may have been
    // left open when it came down alone.
    if (claims(pointer)) resolve(GestureDisposition.accepted);
  }

  @override
  void acceptGesture(int pointer) {
    _open.remove(pointer);
    _won.add(pointer);
  }

  @override
  void rejectGesture(int pointer) {
    if (_open.remove(pointer)) onLost(pointer);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerPanZoomUpdateEvent &&
        !_won.contains(event.pointer) &&
        (event.scale - 1).abs() > pinchThreshold) {
      resolvePointer(event.pointer, GestureDisposition.accepted);
    }
    if (event is PointerUpEvent || event is PointerCancelEvent || event is PointerPanZoomEndEvent) {
      // A lifted pointer has nothing left to lose.
      _open.remove(event.pointer);
      _won.remove(event.pointer);
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) => resolve(GestureDisposition.rejected);

  @override
  String get debugDescription => 'ink';
}
