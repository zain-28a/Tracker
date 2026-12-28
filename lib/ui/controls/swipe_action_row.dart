import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/motion/spring_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';

/// One action behind a row.
@immutable
class SwipeAction {
  /// Describes an action.
  const SwipeAction({
    required this.icon,
    required this.label,
    required this.onTriggered,
    this.removesRow = false,
  });

  /// The glyph, given its colour: muted while pulling, dark once armed.
  final Widget Function(Color color) icon;

  /// What it does; assistive technology lists it on the row.
  final String label;

  /// Does it. Called once per swipe.
  final VoidCallback onTriggered;

  /// Whether the row goes away: it slides out and closes its gap, and then
  /// [onTriggered] is called. Otherwise the row springs back.
  final bool removesRow;
}

/// A row that reveals an action when pulled sideways.
///
/// Pull past the threshold and the action arms: the lane turns white, the
/// glyph grows and `thresholdArm` plays once. Let go there to run it; pull
/// back first to disarm. [startAction] is reached by pulling away from the
/// reading side (to the right in English), [endAction] toward it, and both
/// swap sides in Arabic.
class SwipeActionRow extends StatefulWidget {
  /// Creates a row with actions behind it.
  const SwipeActionRow({
    super.key,
    required this.child,
    this.startAction,
    this.endAction,
    this.mergeSemantics = true,
  });

  /// The row.
  final Widget child;

  /// The action at the reading start.
  final SwipeAction? startAction;

  /// The action at the reading end.
  final SwipeAction? endAction;

  /// Reads the row and its actions as one item. Turn it off when the row
  /// holds a control of its own beside its main tap.
  final bool mergeSemantics;

  /// How far a row must be pulled to arm its action.
  static const double threshold = 84;

  @override
  State<SwipeActionRow> createState() => _SwipeActionRowState();
}

class _SwipeActionRowState extends State<SwipeActionRow> with TickerProviderStateMixin {
  static const Tolerance _pixels = Tolerance(distance: 0.3, velocity: 5);

  /// The row's position in pixels, positive to the right.
  late final SpringController _slide = SpringController(vsync: this, tolerance: _pixels)
    ..addListener(_handleSlide);
  late final SpringController _arm = SpringController(vsync: this);

  /// 1 while the row has its height, 0 once its gap has closed.
  late final SpringController _gap = SpringController(vsync: this, value: 1)
    ..addListener(_handleGap);

  /// Where the finger is, before resistance.
  double _pull = 0;
  bool _armed = false;

  /// The action of a row on its way out, until it has run.
  SwipeAction? _leaving;
  Timer? _return;
  MotionPolicy _policy = MotionPolicy.full;

  double get _width => context.size?.width ?? 0;

  SwipeAction? _actionFor(double offset) {
    if (offset == 0) return null;
    return offset * dirSign(context) > 0 ? widget.startAction : widget.endAction;
  }

  /// Follows the finger up to the threshold, then gives way less and less.
  double _resist(double pull) {
    final distance = pull.abs();
    final hasAction = _actionFor(pull) != null;
    final free = hasAction ? SwipeActionRow.threshold : 0.0;
    final give = hasAction ? 0.55 : 0.12;
    final shown = distance <= free ? distance : free + (distance - free) * give;
    return shown * pull.sign;
  }

  void _dragStart(DragStartDetails details) {
    if (_leaving != null) return;
    _slide.stop();
    // Catch a row that is still springing back where it is.
    _pull = _slide.value;
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (_leaving != null) return;
    _pull += details.delta.dx;
    _slide.jumpTo(_resist(_pull));
    _setArmed(_actionFor(_pull) != null && _pull.abs() >= SwipeActionRow.threshold);
  }

  void _setArmed(bool armed, {bool silent = false}) {
    if (armed == _armed) return;
    _armed = armed;
    if (!silent) {
      FeedbackScope.of(context)
          .play(armed ? FeedbackToken.thresholdArm : FeedbackToken.thresholdDisarm);
    }
    _arm.animateTo(armed ? 1 : 0, spring: AppSprings.release, policy: _policy);
  }

  void _dragEnd(double velocity) {
    if (_leaving != null) return;
    final action = _armed ? _actionFor(_pull) : null;
    if (action != null && action.removesRow) {
      _leaving = action;
      final target = _width * _pull.sign;
      if (_policy.allowsSpatial) {
        _slide.animateTo(target * 1.05, spring: AppSprings.snappy, velocity: velocity);
      } else {
        _slide.jumpTo(target);
      }
      return;
    }
    _setArmed(false, silent: true);
    _slide.animateTo(0, spring: AppSprings.gesture, velocity: velocity, policy: _policy);
    action?.onTriggered();
  }

  void _handleSlide() {
    if (_leaving == null || _gap.target == 0 || _slide.value.abs() < _width) return;
    _gap.animateTo(
      0,
      spring: AppSprings.snappy,
      policy: _policy.allowsSpatial ? _policy : MotionPolicy.minimal,
    );
  }

  void _handleGap() {
    if (_leaving == null || _gap.value > 0.01) return;
    _finish();
  }

  /// Runs the action of a row that has left. If the list keeps the row, it
  /// comes back.
  void _finish() {
    final action = _leaving;
    if (action == null) return;
    _leaving = null;
    action.onTriggered();
    _return = Timer(const Duration(milliseconds: 600), () {
      if (_leaving != null || _gap.target == 1) return;
      _pull = 0;
      _setArmed(false, silent: true);
      _slide.jumpTo(0);
      _gap.animateTo(1, spring: AppSprings.snappy, policy: _policy);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _policy = MotionPolicy.of(context);
  }

  @override
  void dispose() {
    _return?.cancel();
    // A row scrolled away or closed mid-exit still does what was asked.
    final action = _leaving;
    _leaving = null;
    if (action != null) scheduleMicrotask(action.onTriggered);
    _slide.dispose();
    _arm.dispose();
    _gap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.startAction;
    final end = widget.endAction;
    if (start == null && end == null) return widget.child;
    final row = Semantics(
      container: true,
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        for (final action in <SwipeAction?>[start, end])
          if (action != null) CustomSemanticsAction(label: action.label): action.onTriggered,
      },
      child: GestureDetector(
        excludeFromSemantics: true,
        onHorizontalDragStart: _dragStart,
        onHorizontalDragUpdate: _dragUpdate,
        onHorizontalDragEnd: (d) => _dragEnd(d.velocity.pixelsPerSecond.dx),
        onHorizontalDragCancel: () => _dragEnd(0),
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[_slide, _gap]),
          child: widget.child,
          builder: (context, child) {
            final offset = _slide.value;
            final action = _actionFor(offset);
            return ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: _gap.value.clamp(0.0, 1.0),
                child: Stack(
                  children: <Widget>[
                    if (action != null)
                      Positioned(
                        top: 0,
                        bottom: 0,
                        left: offset > 0 ? 0 : null,
                        right: offset > 0 ? null : 0,
                        width: offset.abs(),
                        child: _Lane(action: action, arm: _arm),
                      ),
                    Transform.translate(offset: Offset(offset, 0), child: child),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    return widget.mergeSemantics ? MergeSemantics(child: row) : row;
  }
}

/// The lane a row uncovers: black like a well, white once armed.
class _Lane extends StatelessWidget {
  const _Lane({required this.action, required this.arm});

  final SwipeAction action;
  final ValueListenable<double> arm;

  static const double _iconBox = 28;

  @override
  Widget build(BuildContext context) {
    final spatial = MotionPolicy.of(context).allowsSpatial;
    return ExcludeSemantics(
      child: ValueListenableBuilder<double>(
        valueListenable: arm,
        builder: (context, a, _) {
          final t = a.clamp(0.0, 1.0);
          return ColoredBox(
            color: Color.lerp(AppColors.black, AppColors.ink, t)!,
            child: ClipRect(
              child: OverflowBox(
                minWidth: _iconBox + AppSpacing.md * 2,
                maxWidth: double.infinity,
                child: Center(
                  child: Transform.scale(
                    scale: spatial ? 0.86 + 0.22 * a : 1,
                    child: SizedBox.square(
                      dimension: _iconBox,
                      child: Center(
                        child: action.icon(Color.lerp(AppColors.muted, AppColors.onWhite, t)!),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
