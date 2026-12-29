import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Tells looking at a chart from choosing something on it.
///
/// The charts report every mark a finger, a mouse or a key passes over. While
/// that lasts it is a look, passed on through [onLook]. Lifting the finger or
/// clicking on a mark, or reaching it from the keyboard or a screen reader,
/// is a choice: [onPick] gets the mark, or `null` when the chosen mark is
/// tapped once more. A mouse that only hovers never chooses.
class ChartPick<T extends Object> extends StatefulWidget {
  /// Wraps the chart made by [builder], which must be given the callback it
  /// receives as its `onSelected`.
  const ChartPick({super.key, required this.builder, required this.onPick, this.onLook});

  /// Builds the chart.
  final Widget Function(BuildContext context, ValueChanged<T?> onSelected) builder;

  /// Called with the chosen mark, or `null` to let go of it.
  final ValueChanged<T?> onPick;

  /// Called with the mark being looked at, then `null`.
  final ValueChanged<T?>? onLook;

  @override
  State<ChartPick<T>> createState() => _ChartPickState<T>();
}

class _ChartPickState<T extends Object> extends State<ChartPick<T>> {
  /// The mark selected now, and the last one selected during this touch.
  T? _live;
  T? _touched;
  Offset? _down;
  bool _hovering = false;

  void _selected(T? mark) {
    _live = mark;
    if (mark != null) {
      if (_down != null) {
        _touched = mark;
      } else if (!_hovering) {
        widget.onPick(mark);
      }
    }
    widget.onLook?.call(mark);
  }

  void _up(PointerUpEvent event) {
    final down = _down;
    if (down == null) return;
    // The chart's own recognisers hear of this event after the listener.
    scheduleMicrotask(() {
      if (!mounted) return;
      final mark = _live ?? _touched;
      _down = null;
      _touched = null;
      final tapped = (event.localPosition - down).distance < kTouchSlop;
      // A touch that selected nothing and moved away was a scroll.
      if (mark != null || tapped) widget.onPick(mark);
    });
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    opaque: false,
    onEnter: (_) => _hovering = true,
    onExit: (_) => _hovering = false,
    child: Listener(
      onPointerDown: (event) {
        _down = event.localPosition;
        _touched = null;
      },
      onPointerUp: _up,
      onPointerCancel: (_) => _down = null,
      child: widget.builder(context, _selected),
    ),
  );
}
