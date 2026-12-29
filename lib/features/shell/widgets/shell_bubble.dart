import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../ui/glass/glass.dart';
import 'shell_pager.dart';
import 'shell_tab_layout.dart';

/// The bubble of liquid glass over the open tab (owner decision 57).
///
/// It follows the pager like the rest of the bar, passes under the add button
/// through the narrow of the cradle, and swells under a finger, which can then
/// drag it over the tabs. The pages come along; letting go picks the nearest.
class ShellBubble extends StatefulWidget {
  /// Creates the bubble over [child], the row of tabs.
  const ShellBubble({super.key, required this.pager, required this.layout, required this.child});

  /// Where the pages stand.
  final ShellPagerController pager;

  /// Where the tabs are.
  final ShellTabLayout layout;

  /// The tabs, with the dark behind them.
  final Widget child;

  @override
  State<ShellBubble> createState() => _ShellBubbleState();
}

class _ShellBubbleState extends State<ShellBubble> {
  final ValueNotifier<bool> _held = ValueNotifier<bool>(false);

  /// From the finger to the middle of the bubble.
  double _grip = 0;

  /// The tab the bubble is nearest to while it is dragged.
  int _near = 0;

  ShellPagerController get _pager => widget.pager;

  @override
  void dispose() {
    _held.dispose();
    super.dispose();
  }

  /// How much wider than its place the bubble rests: its edge, where it bends
  /// the light, stays clear of the label.
  static const double _margin = 4;

  DropTarget _target(Size size) {
    final position = _pager.position;
    final mark = widget.layout.markAt(position);
    return DropTarget(
      center: mark.center,
      width: mark.width + _margin,
      velocity: _pager.velocity * widget.layout.pace(position),
    );
  }

  /// The button lets the bubble pass under it, a little further off than the
  /// bar's own edge, and shines on it.
  static DropObstacle _button(Size size) => DropObstacle(
    center: Offset(size.width / 2, GlassBottomBarShape.centerY),
    radius: AppSizes.addButton / 2,
    clearance: AppSizes.addButtonGap + 2,
  );

  bool _isOnBubble(Offset at) {
    final mark = widget.layout.markAt(_pager.position);
    return (at.dx - mark.center).abs() <= mark.width / 2 + _margin;
  }

  void _start(DragStartDetails details) {
    _grip = widget.layout.markAt(_pager.position).center - details.localPosition.dx;
    _near = _pager.position.round();
    _pager.startDrag();
  }

  void _update(DragUpdateDetails details) {
    _pager.dragTo(widget.layout.positionAt(details.localPosition.dx + _grip));
    final near = _pager.position.round();
    if (near == _near) return;
    _near = near;
    FeedbackScope.of(context).play(FeedbackToken.selection);
  }

  void _end() => _pager.endDrag(0, policy: MotionPolicy.of(context));

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) {
      if (_isOnBubble(event.localPosition)) _held.value = true;
    },
    onPointerUp: (_) => _held.value = false,
    onPointerCancel: (_) => _held.value = false,
    child: RawGestureDetector(
      excludeFromSemantics: true,
      gestures: <Type, GestureRecognizerFactory>{
        _GripRecognizer: GestureRecognizerFactoryWithHandlers<_GripRecognizer>(
          _GripRecognizer.new,
          (recognizer) => recognizer
            ..isOnBubble = _isOnBubble
            ..onStart = _start
            ..onUpdate = _update
            ..onEnd = ((_) => _end())
            ..onCancel = null,
        ),
      },
      child: LiquidLens(
        motion: _pager,
        target: _target,
        held: _held,
        obstacle: _button,
        child: widget.child,
      ),
    ),
  );
}

/// A sideways drag that begins on the bubble and nowhere else on the bar.
class _GripRecognizer extends HorizontalDragGestureRecognizer {
  /// Whether a point of the bar lies on the bubble.
  late bool Function(Offset position) isOnBubble;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      isOnBubble(event.localPosition) && super.isPointerAllowed(event);
}
