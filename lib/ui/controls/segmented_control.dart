import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/surface_painting.dart';

/// One choice of a [SegmentedControl].
@immutable
class Segment<T> {
  /// Creates a choice.
  const Segment({required this.value, required this.label});

  /// What choosing it reports.
  final T value;

  /// Its text.
  final String label;
}

/// A row of two to five exclusive choices with a thumb that slides on a
/// spring to the chosen one.
///
/// Tap a segment, or drag along the control and the thumb follows from
/// segment to segment. The order runs left to right in both languages.
class SegmentedControl<T> extends StatefulWidget {
  /// Creates a segmented control.
  const SegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  }) : assert(segments.length >= 2);

  /// The choices, left to right.
  final List<Segment<T>> segments;

  /// The chosen value.
  final T selected;

  /// Called with the new value when the choice changes.
  final ValueChanged<T> onChanged;

  /// Height of the visible track.
  static const double trackHeight = 40;

  /// Space between the track and the thumb.
  static const double trackPadding = 3;

  @override
  State<SegmentedControl<T>> createState() => _SegmentedControlState<T>();
}

class _SegmentedControlState<T> extends State<SegmentedControl<T>> with TickerProviderStateMixin {
  late final SpringController _thumb = SpringController(
    vsync: this,
    value: _index.toDouble(),
    spring: AppSprings.snappy,
  );
  late final SpringController _hold = SpringController(vsync: this);

  int get _index {
    final index = widget.segments.indexWhere((s) => s.value == widget.selected);
    return index < 0 ? 0 : index;
  }

  void _dragTo(double dx, double width) {
    final slot = (dx / width * widget.segments.length).floor().clamp(0, widget.segments.length - 1);
    if (slot == _index) return;
    FeedbackScope.of(context).play(FeedbackToken.selection);
    widget.onChanged(widget.segments[slot].value);
  }

  void _setHeld(bool held) => _hold.animateTo(
    held ? 1 : 0,
    spring: held ? AppSprings.press : AppSprings.release,
    policy: MotionPolicy.of(context),
  );

  @override
  void didUpdateWidget(SegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = _index.toDouble();
    if (_thumb.target == target) return;
    final policy = MotionPolicy.of(context);
    if (policy.allowsSpatial) {
      _thumb.animateTo(target, spring: AppSprings.snappy);
    } else {
      _thumb.jumpTo(target);
    }
  }

  @override
  void dispose() {
    _thumb.dispose();
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GeometryLtr(
    child: SizedBox(
      height: AppSizes.minTouch,
      child: LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          excludeFromSemantics: true,
          onHorizontalDragStart: (_) => _setHeld(true),
          onHorizontalDragUpdate: (d) => _dragTo(d.localPosition.dx, constraints.maxWidth),
          onHorizontalDragEnd: (_) => _setHeld(false),
          onHorizontalDragCancel: () => _setHeld(false),
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SegmentPainter(
                count: widget.segments.length,
                position: _thumb,
                hold: _hold,
              ),
              child: Row(
                children: <Widget>[
                  for (final (i, segment) in widget.segments.indexed)
                    Expanded(child: _buildSegment(i, segment)),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildSegment(int i, Segment<T> segment) => Semantics(
    inMutuallyExclusiveGroup: true,
    child: Pressable(
      onPressed: () {
        if (i != _index) widget.onChanged(segment.value);
      },
      feedback: i == _index ? null : FeedbackToken.selection,
      selected: i == _index,
      semanticLabel: segment.label,
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(AppRadii.segmentThumb),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ReadingDirection(
              child: _SegmentLabel(label: segment.label, index: i, position: _thumb),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Cross-fades the idle and chosen styles as the thumb passes. The two are
/// stacked, so the label keeps one width whichever is showing.
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel({required this.label, required this.index, required this.position});

  final String label;
  final int index;
  final ValueListenable<double> position;

  static final TextStyle _chosen = AppText.weighted(
    AppText.segment,
    FontWeight.w600,
  ).copyWith(color: AppColors.ink);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: position,
    builder: (context, position, _) {
      final t = (1 - (position - index).abs()).clamp(0.0, 1.0);
      Widget layer(TextStyle style, double alpha) => Text(
        label,
        maxLines: 1,
        style: style.copyWith(color: style.color!.withValues(alpha: alpha)),
      );
      return Stack(
        alignment: Alignment.center,
        children: <Widget>[layer(AppText.segment, 1 - t), layer(_chosen, t)],
      );
    },
  );
}

class _SegmentPainter extends CustomPainter {
  _SegmentPainter({required this.count, required this.position, required this.hold})
    : super(repaint: Listenable.merge(<Listenable>[position, hold]));

  final int count;
  final ValueListenable<double> position;
  final ValueListenable<double> hold;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = SegmentedControl.trackPadding;
    final track = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width,
      height: SegmentedControl.trackHeight,
    );
    drawWell(canvas, track, AppRadii.segment);
    final slot = size.width / count;
    final thumb = Rect.fromLTWH(
      slot * position.value + pad,
      track.top + pad,
      slot - pad * 2,
      track.height - pad * 2,
    ).deflate(1.2 * hold.value.clamp(0.0, 1.0));
    drawRaised(canvas, thumb, AppRadii.segmentThumb, RaisedStyle.thumb);
  }

  @override
  bool shouldRepaint(_SegmentPainter oldDelegate) =>
      oldDelegate.count != count || oldDelegate.position != position;
}
