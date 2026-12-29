import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/feedback/feedback_service.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';

/// A white button that acts only after it has been held for half a second.
///
/// While held, a wash of [color] crosses the face from the left and the
/// `resist` haptic tightens; letting go early drains it and the label asks
/// to keep holding. The keyboard and assistive technology, where nothing is
/// pressed by accident, act at once.
class HoldButton extends StatefulWidget {
  /// Creates the button.
  const HoldButton({
    super.key,
    required this.label,
    required this.hintLabel,
    required this.semanticLabel,
    required this.color,
    required this.onHeld,
  });

  /// The label at rest, which says to hold.
  final String label;

  /// The label after a tap that was too short.
  final String hintLabel;

  /// What the button does, for assistive technology.
  final String semanticLabel;

  /// The colour that fills the button.
  final Color color;

  /// Called once the button has been held long enough.
  final VoidCallback onHeld;

  /// How long to hold.
  static const Duration hold = Duration(milliseconds: 500);

  static const double _height = 52;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> with TickerProviderStateMixin {
  /// How far the hold has got. A gauge of real time, not a decoration, so it
  /// runs at every motion level.
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: HoldButton.hold,
    reverseDuration: AppDurations.base,
    animationBehavior: AnimationBehavior.preserve,
  )..addListener(_handleHold);

  bool _byPointer = false;
  bool _done = false;
  bool _hinted = false;

  void _handlePressed(bool down) {
    if (_done) return;
    if (down) {
      _byPointer = true;
      _hold.forward();
    } else {
      _hold.reverse();
      // The tap that ends the press is reported in this same event.
      scheduleMicrotask(() => _byPointer = false);
    }
  }

  void _handleHold() {
    if (_done || _hold.status != AnimationStatus.forward) {
      if (!_done && _hold.status == AnimationStatus.completed) _finish();
      return;
    }
    FeedbackScope.of(context).play(FeedbackToken.resist, intensity: _hold.value);
  }

  void _handleTap() {
    if (_done) return;
    if (_byPointer) {
      setState(() => _hinted = true);
    } else {
      _finish();
    }
  }

  void _finish() {
    _done = true;
    widget.onHeld();
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spatial = MotionPolicy.of(context).allowsSpatial;
    return PressReaction(
      builder: (context, press, onPressedChanged) => Pressable(
        onPressed: _handleTap,
        feedback: null,
        pressedScale: 0.985,
        semanticLabel: widget.semanticLabel,
        excludeSemantics: true,
        borderRadius: AppRadii.pillBorder,
        onPressedChanged: (down) {
          onPressedChanged(down);
          _handlePressed(down);
        },
        child: RaisedSurface(
          style: RaisedStyle.white,
          radius: AppRadii.pill,
          press: press,
          child: CustomPaint(
            painter: _WashPainter(_hold, widget.color, sweeps: spatial),
            child: SizedBox(
              height: HoldButton._height,
              child: Center(
                child: AnimatedSwitcher(
                  duration: MotionPolicy.of(context)
                      .duration(AppDurations.base, reduced: AppDurations.reducedFade),
                  child: Text(
                    _hinted ? widget.hintLabel : widget.label,
                    key: ValueKey<bool>(_hinted),
                    style: AppText.button,
                    maxLines: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The colour that crosses the face; with reduced motion it fades in instead.
class _WashPainter extends CustomPainter {
  const _WashPainter(this.progress, this.color, {required this.sweeps}) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final bool sweeps;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t == 0) return;
    // The face stops above the button's lower edge, and the content is
    // centred on it.
    final edge = RaisedStyle.white.edge;
    final face = Rect.fromLTRB(0, edge / 2, size.width, size.height - edge / 2);
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(face, Radius.circular(face.height / 2)))
      ..drawRect(
        sweeps ? Rect.fromLTWH(0, face.top, size.width * t, face.height) : face,
        Paint()..color = color.withValues(alpha: sweeps ? 0.85 : 0.85 * t),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_WashPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.sweeps != sweeps ||
      oldDelegate.progress != progress;
}
