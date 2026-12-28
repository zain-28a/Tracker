import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/motion/pressable.dart';

/// The rhythm of a held button: the first repeat after 400 ms, then faster
/// and faster, from 150 ms down to 40 ms.
abstract final class HoldRepeat {
  /// The wait before the first repeat.
  static const Duration first = Duration(milliseconds: 400);

  static const List<int> _steps = <int>[150, 100, 60, 40];

  /// How many repeats play at each speed before the next one.
  static const int repeatsPerSpeed = 4;

  /// The wait after repeat number [count] (the first repeat is 1).
  static Duration after(int count) {
    final stage = (count - 1) ~/ repeatsPerSpeed;
    return Duration(milliseconds: _steps[stage < _steps.length ? stage : _steps.length - 1]);
  }
}

/// A [Pressable] that acts at pointer down, repeats while held, or both.
///
/// Keyboard and assistive technology activate it once per press as usual.
/// [onTrigger] plays its own feedback, because only it knows whether the step
/// was accepted.
class HoldPressable extends StatefulWidget {
  /// Creates a hold-aware pressable.
  const HoldPressable({
    super.key,
    required this.child,
    required this.onTrigger,
    required this.semanticLabel,
    this.commitOnDown = false,
    this.repeats = false,
    this.pressedScale = 0.97,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.onPressedChanged,
  });

  /// The surface.
  final Widget child;

  /// One step; `null` disables the button and ends a hold in progress.
  final VoidCallback? onTrigger;

  /// What assistive technology reads.
  final String semanticLabel;

  /// Acts the moment a pointer lands. Only outside scrolling content.
  final bool commitOnDown;

  /// Repeats while held, at the rhythm of [HoldRepeat].
  final bool repeats;

  /// The scale at full press.
  final double pressedScale;

  /// The shape of the focus ring.
  final BorderRadius borderRadius;

  /// Called when the pressed look turns on or off.
  final ValueChanged<bool>? onPressedChanged;

  @override
  State<HoldPressable> createState() => _HoldPressableState();
}

class _HoldPressableState extends State<HoldPressable> {
  Timer? _timer;
  int _repeats = 0;

  /// Whether the press in progress has already acted, so that its release
  /// must not act again.
  bool _acted = false;

  void _handleChanged(bool down) {
    widget.onPressedChanged?.call(down);
    _timer?.cancel();
    if (down) {
      _acted = widget.commitOnDown;
      _repeats = 0;
      if (widget.repeats) _timer = Timer(HoldRepeat.first, _repeat);
      if (widget.commitOnDown) widget.onTrigger?.call();
    } else {
      // The release activates in this same event, before any microtask. After
      // that a keyboard press must count again.
      scheduleMicrotask(() => _acted = false);
    }
  }

  void _repeat() {
    if (!mounted || widget.onTrigger == null) return;
    _acted = true;
    _repeats++;
    _timer = Timer(HoldRepeat.after(_repeats), _repeat);
    widget.onTrigger!();
  }

  void _activate() {
    if (_acted) {
      _acted = false;
      return;
    }
    widget.onTrigger?.call();
  }

  @override
  void didUpdateWidget(HoldPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTrigger == null) _timer?.cancel();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: widget.onTrigger == null ? null : _activate,
    feedback: null,
    pressedScale: widget.pressedScale,
    semanticLabel: widget.semanticLabel,
    excludeSemantics: true,
    borderRadius: widget.borderRadius,
    onPressedChanged: _handleChanged,
    child: widget.child,
  );
}
