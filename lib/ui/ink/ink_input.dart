import 'dart:math' as math;

import 'package:flutter/gestures.dart';

import 'ink_controller.dart';
import 'ink_smoother.dart';

/// What a pointer that is down is doing.
enum _Role { draw, navigate, ignored }

class _Contact {
  _Contact(this.role, this.kind, PointerDownEvent event)
    : start = event.localPosition,
      position = event.localPosition,
      onScreen = event.position,
      since = event.timeStamp;

  _Role role;
  final PointerDeviceKind kind;
  final Offset start;
  final Duration since;
  Offset position;

  /// Where it is on the screen. The canvas itself may move under the hand.
  Offset onScreen;
}

/// Decides what each pointer on the canvas does.
///
/// It works on raw pointer events, so ink starts on the very event that puts
/// the pen down, with no wait for gestures to be told apart. The engine
/// delivers every reading of a fast digitiser as its own event, so none is
/// lost between frames.
///
/// - A stylus always draws; its eraser end or button erases. From then on,
///   in the automatic finger mode, a finger moves the page.
/// - A touch that lands while a stylus is on or just over the page is a palm
///   and does nothing until it is lifted. One that was already there when the
///   pen came down is dropped too, with whatever it had begun.
/// - A finger draws or moves the page. A second finger soon after the first
///   turns a stroke just begun into a pinch; later it is taken for a palm.
/// - A mouse draws with its main button and moves the page with the others.
class InkInput {
  /// Creates the input of [controller].
  InkInput(
    this.controller, {
    required this.onHold,
    required this.onRelease,
    this.onScrollAround,
    this.scrollsAround,
  });

  /// What the pointers act on.
  final InkController controller;

  /// Called when a hand takes hold of the page, to stop its momentum.
  final void Function() onHold;

  /// Called when it lets go, with the page's speed in pixels per second.
  final void Function(Offset velocity) onRelease;

  /// Called with how far two fingers moved up or down while the whole page is
  /// in view, when [scrollsAround] says that something else can move.
  final void Function(double delta)? onScrollAround;

  /// Whether [onScrollAround] has a use for the movement.
  final bool Function()? scrollsAround;

  /// How long after a stylus was last sensed a new touch counts as a palm.
  static const Duration palmWindow = Duration(milliseconds: 400);

  /// How long, or how far, a stroke by finger can still become a pinch.
  static const Duration _pinchWindow = Duration(milliseconds: 150);
  static const double _pinchTravel = 12;

  final Map<int, _Contact> _contacts = <int, _Contact>{};
  int? _drawing;
  Duration? _stylusAt;

  // The hold on the page.
  bool _holding = false;
  double _span = 0;
  double _scrolledTo = 0;
  VelocityTracker _velocity = VelocityTracker.withKind(PointerDeviceKind.touch);

  /// Whether the canvas has use for [pointer], so that a scroll view around
  /// it must not take it. A single finger that neither draws nor has
  /// anywhere to move the page is left to the surroundings.
  bool claims(int pointer) {
    final contact = _contacts[pointer];
    if (contact == null) return false;
    return contact.role != _Role.navigate ||
        controller.viewport.canPan ||
        _navigators.length > 1 ||
        contact.kind == PointerDeviceKind.mouse;
  }

  /// A pointer came down.
  void down(PointerDownEvent event) {
    switch (event.kind) {
      case PointerDeviceKind.stylus || PointerDeviceKind.invertedStylus:
        _stylusDown(event);
      case PointerDeviceKind.mouse:
        final draws = event.buttons & kPrimaryButton != 0 && _drawing == null;
        final contact = _contacts[event.pointer] = _Contact(
          draws ? _Role.draw : _Role.navigate,
          event.kind,
          event,
        );
        if (draws) {
          // The page must rest under the stroke.
          _ignoreOthers(contact);
          _beginDrawing(event, contact);
        } else {
          _regrip();
        }
      case PointerDeviceKind.touch || PointerDeviceKind.unknown || PointerDeviceKind.trackpad:
        _touchDown(event);
    }
  }

  /// A pointer moved.
  void move(PointerMoveEvent event) {
    final contact = _contacts[event.pointer];
    if (contact == null) return;
    contact
      ..position = event.localPosition
      ..onScreen = event.position;
    if (_isStylus(event.kind)) _stylusAt = event.timeStamp;
    switch (contact.role) {
      case _Role.draw:
        controller.extendStroke(_sampleOf(event));
      case _Role.navigate:
        _navigate(event, contact);
      case _Role.ignored:
        break;
    }
  }

  /// A pointer was lifted.
  void up(PointerUpEvent event) => _lift(event, cancelled: false);

  /// A pointer was taken away by the system.
  void cancel(PointerCancelEvent event) => _lift(event, cancelled: true);

  /// A pointer hovers. A stylus near the page announces a palm.
  void hover(PointerHoverEvent event) {
    if (!_isStylus(event.kind)) return;
    controller.stylusSeen = true;
    _stylusAt = event.timeStamp;
  }

  /// The surroundings took [pointer] over, for instance to scroll.
  void abandon(int pointer) {
    final contact = _contacts.remove(pointer);
    if (contact == null) return;
    if (pointer == _drawing) {
      _drawing = null;
      controller.cancelStroke();
    }
    if (contact.role == _Role.navigate) _regrip();
  }

  /// Forgets every pointer, for a canvas that is going away or was disabled.
  /// What they had begun is for [InkController.release] to end.
  void reset() {
    _drawing = null;
    _holding = false;
    _contacts.clear();
  }

  void _stylusDown(PointerDownEvent event) {
    controller.stylusSeen = true;
    _stylusAt = event.timeStamp;
    final holder = _drawing;
    if (holder != null && _isStylus(_contacts[holder]!.kind)) {
      _contacts[event.pointer] = _Contact(_Role.ignored, event.kind, event);
      return;
    }
    if (holder != null) {
      controller.cancelStroke();
      _drawing = null;
    }
    final contact = _contacts[event.pointer] = _Contact(_Role.draw, event.kind, event);
    _ignoreOthers(contact);
    _beginDrawing(event, contact);
  }

  /// Drops whatever the pointers other than [contact] were doing.
  void _ignoreOthers(_Contact contact) {
    for (final other in _contacts.values) {
      if (other != contact) other.role = _Role.ignored;
    }
    _regrip();
  }

  void _touchDown(PointerDownEvent event) {
    final contact = _contacts[event.pointer] = _Contact(_Role.navigate, event.kind, event);
    final holder = _drawing;
    if (_isPalm(event)) {
      contact.role = _Role.ignored;
    } else if (holder != null) {
      final first = _contacts[holder]!;
      final young =
          event.timeStamp - first.since < _pinchWindow ||
          (first.position - first.start).distance < _pinchTravel;
      if (first.kind == PointerDeviceKind.mouse || !young) {
        contact.role = _Role.ignored;
      } else {
        controller.cancelStroke();
        _drawing = null;
        first.role = _Role.navigate;
        _regrip();
      }
    } else if (_navigators.length == 1 && controller.fingerDraws) {
      contact.role = _Role.draw;
      _beginDrawing(event, contact);
    } else {
      _regrip();
    }
  }

  bool _isPalm(PointerDownEvent event) {
    final holder = _drawing;
    if (holder != null && _isStylus(_contacts[holder]!.kind)) return true;
    final last = _stylusAt;
    return last != null && event.timeStamp - last < palmWindow;
  }

  void _beginDrawing(PointerDownEvent event, _Contact contact) {
    final viewport = controller.viewport;
    onHold();
    // Ink cannot be put on a page that is still springing back.
    final (:zoom, :offset) = viewport.settled;
    viewport
      ..moveTo(zoom, offset)
      ..isMoving = false;
    if (!(Offset.zero & viewport.page).contains(viewport.toPage(event.localPosition))) {
      // Beside the page: nothing to draw on, but a finger may still pinch.
      if (event.kind == PointerDeviceKind.touch) {
        contact.role = _Role.navigate;
      } else {
        _contacts.remove(event.pointer);
      }
      return;
    }
    _drawing = event.pointer;
    final eraserButton =
        event.kind == PointerDeviceKind.stylus && event.buttons & kPrimaryStylusButton != 0;
    controller.beginStroke(
      _sampleOf(event),
      precise: _isStylus(event.kind),
      erase: event.kind == PointerDeviceKind.invertedStylus || eraserButton,
    );
  }

  void _lift(PointerEvent event, {required bool cancelled}) {
    final contact = _contacts.remove(event.pointer);
    if (contact == null) return;
    if (_isStylus(contact.kind)) _stylusAt = event.timeStamp;
    if (event.pointer == _drawing) {
      _drawing = null;
      // The system cancels a touch it takes for a palm, but a pen's stroke
      // is always meant: keep it.
      if (cancelled && !_isStylus(contact.kind)) {
        controller.cancelStroke();
      } else {
        controller.endStroke();
      }
    } else if (contact.role == _Role.navigate) {
      _regrip(flinging: !cancelled);
    }
  }

  // Moving the page.

  Iterable<_Contact> get _navigators =>
      _contacts.values.where((contact) => contact.role == _Role.navigate);

  /// Takes hold of the page anew after the set of fingers on it changed.
  void _regrip({bool flinging = false}) {
    final fingers = _navigators.toList();
    if (fingers.isEmpty) {
      if (_holding) {
        _holding = false;
        onRelease(flinging ? _velocity.getVelocity().pixelsPerSecond : Offset.zero);
      }
      return;
    }
    _velocity = VelocityTracker.withKind(fingers.first.kind);
    // One finger must travel first, or a resting hand would shift the page.
    // But laid on a page still in motion, it stops it.
    if (fingers.length > 1 || _holding || controller.viewport.isMoving) _hold(fingers);
  }

  void _hold(List<_Contact> fingers) {
    if (!_holding) onHold();
    _holding = true;
    final focal = _focalOf(fingers);
    _span = _spanOf(fingers, focal);
    _scrolledTo = _heightOf(fingers);
    controller.viewport.beginGesture(focal);
  }

  void _navigate(PointerMoveEvent event, _Contact contact) {
    final fingers = _navigators.toList();
    if (!_holding) {
      final slop = contact.kind == PointerDeviceKind.mouse ? kPrecisePointerPanSlop : kTouchSlop;
      if (!controller.viewport.canPan) return;
      if ((contact.position - contact.start).distance < slop) return;
      _hold(fingers);
    }
    if (fingers.length > 1 &&
        (scrollsAround?.call() ?? false) &&
        !controller.viewport.canPan &&
        (_spanOf(fingers, _focalOf(fingers)) / _span - 1).abs() < _pinchShare) {
      final height = _heightOf(fingers);
      onScrollAround!(height - _scrolledTo);
      _scrolledTo = height;
      return;
    }
    final focal = _focalOf(fingers);
    _velocity.addPosition(event.timeStamp, focal);
    final span = _spanOf(fingers, focal);
    controller.viewport.updateGesture(
      focal,
      magnification: fingers.length > 1 && _span > 0 ? span / _span : 1,
    );
  }

  /// Two fingers this much further apart or closer together are a pinch.
  static const double _pinchShare = 0.12;

  static double _heightOf(List<_Contact> fingers) =>
      fingers.fold(0.0, (sum, finger) => sum + finger.onScreen.dy) / fingers.length;

  static Offset _focalOf(List<_Contact> fingers) =>
      fingers.fold(Offset.zero, (sum, finger) => sum + finger.position) / fingers.length.toDouble();

  /// The fingers' mean distance from [focal], but not less than a few pixels:
  /// fingers that nearly touch must not magnify without bound.
  static double _spanOf(List<_Contact> fingers, Offset focal) => math.max(
    8,
    fingers.fold(0.0, (sum, finger) => sum + (finger.position - focal).distance) / fingers.length,
  );

  // Reading events.

  static bool _isStylus(PointerDeviceKind kind) =>
      kind == PointerDeviceKind.stylus || kind == PointerDeviceKind.invertedStylus;

  /// Pressure is believed only from a stylus: fingers and mice report a
  /// constant or a guess from the contact's size.
  static InkSample _sampleOf(PointerEvent event) {
    final range = event.pressureMax - event.pressureMin;
    final sensed = _isStylus(event.kind) && range > 0;
    return InkSample(
      event.localPosition,
      event.timeStamp,
      pressure: sensed
          ? ((event.pressure - event.pressureMin) / range).clamp(0.0, 1.0).toDouble()
          : null,
      tilt: _isStylus(event.kind) ? (event.tilt / (math.pi / 2)).clamp(0.0, 1.0).toDouble() : 0,
    );
  }
}
