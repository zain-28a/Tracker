import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_rate_limiter.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../depth/surface_painting.dart';
import 'wheel_group.dart';
import 'wheel_lens.dart';

/// A wheel of values that snaps to one and ticks for each row that passes.
///
/// Spin it, tap a row to bring it to the middle, or use the arrow keys on a
/// laptop. Assistive technology gets one adjustable value. It belongs in a
/// `WheelGroup`, which gives it its well and the lens over the chosen row.
class WheelPicker extends StatefulWidget {
  /// Creates a wheel over [itemCount] rows.
  const WheelPicker({
    super.key,
    required this.itemCount,
    required this.index,
    required this.labelOf,
    required this.onChanged,
    required this.semanticLabel,
    this.looping = false,
    this.visibleRows = 5,
  }) : assert(itemCount > 0 && index >= 0 && index < itemCount),
       assert(visibleRows >= 3);

  /// How many values there are.
  final int itemCount;

  /// The chosen value.
  final int index;

  /// The text of a value.
  final String Function(int index) labelOf;

  /// Called each time another value reaches the middle.
  final ValueChanged<int> onChanged;

  /// Names the wheel for assistive technology.
  final String semanticLabel;

  /// Continues from the last value to the first, as minutes do.
  final bool looping;

  /// How many rows show at once.
  final int visibleRows;

  /// Height of a row at the default text size.
  static const double rowHeight = 38;

  /// The shortest time between two ticks.
  static const Duration tickInterval = FeedbackRateLimiter.tickInterval;

  /// Height of a row at the user's text size.
  static double rowHeightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(rowHeight).clamp(rowHeight, rowHeight * 1.6);

  @override
  State<WheelPicker> createState() => _WheelPickerState();
}

class _WheelPickerState extends State<WheelPicker> {
  late final FixedExtentScrollController _controller = FixedExtentScrollController(
    initialItem: widget.index,
  );
  final FocusNode _focus = FocusNode();
  bool _focusRing = false;

  /// The row in the middle. A looping wheel counts past the ends.
  late int _row;

  /// Whether the wheel is being moved to a value it was given, not one the
  /// user is choosing. It neither ticks nor reports then.
  bool _following = false;
  bool _scrolling = false;
  Duration _lastTick = Duration.zero;
  int? _tickedRow;

  int _indexOf(int row) => row % widget.itemCount;

  /// This wheel as the lens of the group sees it.
  late final WheelColumn _column = WheelColumn(
    controller: _controller,
    positionOf: () => _controller.hasClients && _controller.position.hasPixels
        ? _controller.offset / _rowHeight
        : widget.index.toDouble(),
    labelAt: (row) => widget.looping || (row >= 0 && row < widget.itemCount)
        ? widget.labelOf(_indexOf(row))
        : null,
    boxOf: () => mounted ? context.findRenderObject() as RenderBox? : null,
  );
  WheelGroupState? _group;
  double _rowHeight = WheelPicker.rowHeight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rowHeight = WheelPicker.rowHeightOf(context);
    final group = WheelColumn.groupOf(context);
    if (group == _group) return;
    _group?.detach(_column);
    _group = group?..attach(_column);
  }

  void _tick() {
    _tickedRow = _row;
    _lastTick = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    FeedbackScope.of(context).play(FeedbackToken.tick);
  }

  void _handleRow(int row) {
    if (row == _row) return;
    _row = row;
    if (_following) return;
    final since = SchedulerBinding.instance.currentSystemFrameTimeStamp - _lastTick;
    if (since >= WheelPicker.tickInterval) _tick();
    widget.onChanged(_indexOf(row));
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      _scrolling = true;
      _tickedRow = _row;
      if (notification.dragDetails != null) _following = false;
    } else if (notification is ScrollEndNotification) {
      _scrolling = false;
      // A fast spin swallows ticks; the row it lands on always gets one.
      if (!_following && _tickedRow != _row) _tick();
      _following = false;
      // Not during layout, and only if the parent settled on another value.
      SchedulerBinding.instance.addPostFrameCallback((_) => _follow());
    }
    return false;
  }

  /// Turns to the value the parent holds, if the wheel shows another.
  void _follow() {
    if (!mounted || _scrolling || !_controller.hasClients) return;
    if (_indexOf(_row) == widget.index) return;
    var delta = widget.index - _indexOf(_row);
    if (widget.looping) {
      // The short way round.
      final count = widget.itemCount;
      delta = (delta + count ~/ 2) % count - count ~/ 2;
    }
    final row = _row + delta;
    _following = true;
    final sameText = widget.labelOf(widget.index) == widget.labelOf(_indexOf(_row));
    if (sameText || !MotionPolicy.of(context).allowsSpatial) {
      _controller.jumpToItem(row);
      _row = row;
      _following = false;
    } else {
      _controller.animateToItem(row, duration: AppDurations.medium, curve: AppCurves.standard);
    }
  }

  /// Moves the choice by [rows] as if the user had turned the wheel.
  void _turn(int rows) {
    var row = _controller.selectedItem + rows;
    if (!widget.looping) row = row.clamp(0, widget.itemCount - 1);
    if (row == _controller.selectedItem) return;
    _following = false;
    if (MotionPolicy.of(context).allowsSpatial) {
      _controller.animateToItem(row, duration: AppDurations.medium, curve: AppCurves.standard);
    } else {
      _controller.jumpToItem(row);
    }
  }

  void _handleTap(TapUpDetails details, double rowHeight) {
    final middle = rowHeight * widget.visibleRows / 2;
    _turn(((details.localPosition.dy - middle) / rowHeight).round());
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final rows = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.pageUp => -5,
      LogicalKeyboardKey.pageDown => 5,
      _ => 0,
    };
    if (rows == 0) return KeyEventResult.ignored;
    _turn(rows);
    return KeyEventResult.handled;
  }

  @override
  void initState() {
    super.initState();
    _row = widget.index;
  }

  @override
  void didUpdateWidget(WheelPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_scrolling && _indexOf(_row) != widget.index) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _follow());
    }
  }

  @override
  void dispose() {
    _group?.detach(_column);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rowHeight = WheelPicker.rowHeightOf(context);
    final index = widget.index;
    final hasNext = widget.looping || index < widget.itemCount - 1;
    final hasPrevious = widget.looping || index > 0;
    final wheel = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) => _handleTap(details, rowHeight),
      child: NotificationListener<ScrollNotification>(
        onNotification: _handleScroll,
        child: ListWheelScrollView.useDelegate(
          controller: _controller,
          physics: const FixedExtentScrollPhysics(parent: BouncingScrollPhysics()),
          itemExtent: rowHeight,
          diameterRatio: 1.5,
          perspective: 0.004,
          onSelectedItemChanged: _handleRow,
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: widget.looping ? null : widget.itemCount,
            builder: (context, row) => _WheelRow(
              row: row,
              label: widget.labelOf(_indexOf(row)),
              controller: _controller,
              initialRow: widget.index,
              reach: widget.visibleRows / 2,
              rowHeight: rowHeight,
            ),
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: widget.labelOf(index),
      increasedValue: hasNext ? widget.labelOf(_indexOf(index + 1)) : null,
      decreasedValue: hasPrevious ? widget.labelOf(_indexOf(index - 1)) : null,
      onIncrease: hasNext ? () => _turn(1) : null,
      onDecrease: hasPrevious ? () => _turn(-1) : null,
      excludeSemantics: true,
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _handleKey,
        onFocusChange: (focused) {
          final ring =
              focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
          if (ring != _focusRing) setState(() => _focusRing = ring);
        },
        child: SizedBox(
          height: rowHeight * widget.visibleRows,
          child: CustomPaint(
            foregroundPainter: _focusRing ? _RingPainter(rowHeight) : null,
            child: wheel,
          ),
        ),
      ),
    );
  }
}

/// One row, brighter the nearer it is to the middle. The fade is in the text
/// colour, so the wheel needs no mask layer.
class _WheelRow extends StatelessWidget {
  const _WheelRow({
    required this.row,
    required this.label,
    required this.controller,
    required this.initialRow,
    required this.reach,
    required this.rowHeight,
  });

  final int row;
  final String label;
  final FixedExtentScrollController controller;
  final int initialRow;
  final double reach;
  final double rowHeight;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final position = controller.hasClients && controller.position.hasPixels
          ? controller.offset / rowHeight
          : initialRow.toDouble();
      final distance = (position - row).abs();
      final color = Color.lerp(AppColors.ink, AppColors.muted, distance.clamp(0.0, 1.0))!;
      final alpha = math.max(0.0, 1 - math.max(0.0, distance - 0.5) / (reach + 0.2));
      // The lens enlarges what is under it; it bends only at its edges.
      final near = (1 - distance).clamp(0.0, 1.0);
      return Center(
        child: Transform.scale(
          scale: 1 + (LensWarp.magnification - 1) * near,
          child: Text(
            label,
            maxLines: 1,
            // By its own words, as the lens draws it.
            textDirection: directionOfText(label),
            style: AppText.figureHeroUnit.copyWith(color: color.withValues(alpha: alpha)),
          ),
        ),
      );
    },
  );
}

/// The keyboard focus ring round the chosen row.
class _RingPainter extends CustomPainter {
  const _RingPainter(this.rowHeight);

  final double rowHeight;

  @override
  void paint(Canvas canvas, Size size) => drawSoftRect(
    canvas,
    Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width,
      height: rowHeight,
    ).deflate(1),
    10,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.focusRing,
  );

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.rowHeight != rowHeight;
}
