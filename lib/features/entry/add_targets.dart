import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n.dart';
import '../../core/motion/pressable.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/models.dart';
import '../../ui/controls/controls.dart';
import '../trackers/icons/tracker_glyph.dart';

/// How a tracker stands today, shown by a small badge on its target.
enum AddTargetState {
  /// Nothing to say.
  open,

  /// Today's goal is met.
  done,

  /// Its timer is live.
  timing,
}

/// The trackers as large discs in their own colours, four or more to a row.
class AddTargets extends StatelessWidget {
  /// Shows [trackers].
  const AddTargets({
    super.key,
    required this.trackers,
    required this.stateOf,
    required this.onPressed,
  });

  /// The trackers, in order.
  final List<Tracker> trackers;

  /// How each one stands.
  final AddTargetState Function(Tracker tracker) stateOf;

  /// Logs to one.
  final ValueChanged<Tracker> onPressed;

  static const double _gap = AppSpacing.sm;
  static const double _narrowest = 78;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final columns = ((width + _gap) / (_narrowest + _gap)).floor().clamp(3, 6);
      final cell = (width - _gap * (columns - 1)) / columns;
      return Wrap(
        spacing: _gap,
        runSpacing: AppSpacing.md,
        children: <Widget>[
          for (final tracker in trackers)
            SizedBox(
              // A hair less, so that rounding never breaks the row.
              width: cell - 0.01,
              child: _Target(
                key: ValueKey<String>(tracker.id),
                tracker: tracker,
                state: stateOf(tracker),
                onPressed: () => onPressed(tracker),
              ),
            ),
        ],
      );
    },
  );
}

class _Target extends StatelessWidget {
  const _Target({super.key, required this.tracker, required this.state, required this.onPressed});

  final Tracker tracker;
  final AddTargetState state;
  final VoidCallback onPressed;

  static const double _disc = 58;
  static const double _badge = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PressReaction(
      builder: (context, press, onPressedChanged) => Pressable(
        onPressed: onPressed,
        pressedScale: 0.94,
        semanticLabel: switch (state) {
          AddTargetState.open => l10n.entryAddLogTo(tracker.name),
          AddTargetState.done => l10n.entryAddLogToDone(tracker.name),
          AddTargetState.timing => l10n.entryAddLogToTiming(tracker.name),
        },
        excludeSemantics: true,
        borderRadius: AppRadii.fieldBorder,
        onPressedChanged: onPressedChanged,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox.square(
              dimension: _disc,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _DiscPainter(Color(tracker.color), press),
                      child: TrackerGlyph(
                        iconKey: tracker.icon,
                        size: 26,
                        color: AppColors.onWhite.withValues(alpha: 0.82),
                      ),
                    ),
                  ),
                  if (state != AddTargetState.open)
                    PositionedDirectional(
                      end: -2,
                      top: -2,
                      width: _badge,
                      height: _badge,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.ink,
                          shape: BoxShape.circle,
                          border: Border.fromBorderSide(
                            BorderSide(color: AppColors.sheet, width: 2),
                          ),
                        ),
                        child: Center(
                          child: GlyphIcon(
                            state == AddTargetState.done ? Glyph.check : Glyph.play,
                            size: 9,
                            stroke: 2,
                            color: AppColors.onWhite,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tracker.name,
              style: AppText.meta.copyWith(color: AppColors.soft),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// A coloured key: lit along the top, shaded along the bottom, as in the
/// mock. Its shadow and shade shrink as it goes down.
class _DiscPainter extends CustomPainter {
  const _DiscPainter(this.color, this.press) : super(repaint: press);

  final Color color;
  final ValueListenable<double> press;

  @override
  void paint(Canvas canvas, Size size) {
    final up = 1 - press.value.clamp(0.0, 1.0);
    final disc = Offset.zero & size;
    final radius = size.shortestSide / 2;
    canvas.drawCircle(
      disc.center.translate(0, 5 * up),
      radius - 2,
      Paint()
        ..color = AppColors.black
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    final face = Path()..addOval(disc);
    canvas
      ..save()
      ..clipPath(face)
      ..drawPath(face, Paint()..color = color)
      // The inner edges: what is left of the disc when it is moved aside.
      ..drawPath(
        Path.combine(PathOperation.difference, face, face.shift(const Offset(0, 2))),
        Paint()..color = AppColors.ink.withValues(alpha: 0.2 + 0.25 * up),
      )
      ..drawPath(
        Path.combine(PathOperation.difference, face, face.shift(Offset(0, -1 - 3 * up))),
        Paint()..color = AppColors.black.withValues(alpha: 0.25),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_DiscPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.press != press;
}
