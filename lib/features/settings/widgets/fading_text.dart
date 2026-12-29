import 'package:flutter/widgets.dart';

import '../../../core/motion/app_curves.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';

/// Text that cross-fades as a whole when it changes and lets its height
/// follow. The letters themselves never move, as Arabic requires.
class FadingText extends StatelessWidget {
  /// Shows [text] in [style].
  const FadingText(this.text, {super.key, required this.style, this.announce = false});

  /// The text.
  final String text;

  /// Its style.
  final TextStyle style;

  /// Whether assistive technology reads a new text out by itself.
  final bool announce;

  /// Not zero: an [AnimatedSize] without a duration ends inside its own layout
  /// and asserts.
  static const Duration _atOnce = Duration(milliseconds: 1);

  @override
  Widget build(BuildContext context) {
    final policy = MotionPolicy.of(context);
    final fade = policy.duration(AppDurations.base, reduced: AppDurations.reducedFade);
    return Semantics(
      liveRegion: announce,
      child: AnimatedSize(
        duration: policy.allowsSpatial ? AppDurations.base : _atOnce,
        curve: AppCurves.standard,
        alignment: AlignmentDirectional.topStart,
        child: AnimatedSwitcher(
          duration: fade,
          switchInCurve: AppCurves.swapIn,
          switchOutCurve: AppCurves.swapOut.flipped,
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.topStart,
            children: <Widget>[
              // The text on its way out keeps its place but not its height.
              for (final child in previous)
                PositionedDirectional(
                  top: 0,
                  start: 0,
                  end: 0,
                  child: ExcludeSemantics(child: child),
                ),
              ?current,
            ],
          ),
          child: SizedBox(
            key: ValueKey<String>(text),
            width: double.infinity,
            child: Text(text, style: style),
          ),
        ),
      ),
    );
  }
}
