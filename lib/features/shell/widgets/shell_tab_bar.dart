import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/pressable.dart';
import '../../../core/motion/spring_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/glass/glass.dart';

/// The row of tab labels on the bottom bar, two on each side of the cradle,
/// left to right in every language.
///
/// One dot marks the current tab. It travels on a spring and lights the label
/// it reaches, so a change of mind half way bends it back.
class ShellTabBar extends StatefulWidget {
  /// Creates the row.
  const ShellTabBar({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  /// The four tab names, left to right.
  final List<String> labels;

  /// The index of the current tab.
  final int selected;

  /// Called with the tapped index, the current one included.
  final ValueChanged<int> onSelected;

  /// The centre of tab [index] of [count] in a bar [width] wide.
  static double centerOf(int index, int count, double width) {
    final tab = (width - GlassBottomBarShape.centerGap - _edge * 2) / count;
    final gap = index >= count ~/ 2 ? GlassBottomBarShape.centerGap : 0.0;
    return _edge + tab * (index + 0.5) + gap;
  }

  /// The mock keeps the labels a little off the round ends of the bar.
  static const double _edge = 6;

  @override
  State<ShellTabBar> createState() => _ShellTabBarState();
}

class _ShellTabBarState extends State<ShellTabBar> with SingleTickerProviderStateMixin {
  /// The place of the dot, in tab indices.
  late final SpringController _place = SpringController(
    vsync: this,
    value: widget.selected.toDouble(),
    spring: AppSprings.snappy,
  );

  @override
  void didUpdateWidget(ShellTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.selected.toDouble();
    if (_place.target == target) return;
    if (MotionPolicy.of(context).allowsSpatial) {
      _place.animateTo(target);
    } else {
      _place.jumpTo(target);
    }
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final half = widget.labels.length ~/ 2;
    Widget tab(int i) => Expanded(
      child: _Tab(
        label: widget.labels[i],
        index: i,
        place: _place,
        selected: i == widget.selected,
        onPressed: () => widget.onSelected(i),
      ),
    );
    return GeometryLtr(
      child: CustomPaint(
        painter: _DotPainter(_place, widget.labels.length),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: ShellTabBar._edge),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (var i = 0; i < half; i++) tab(i),
              const SizedBox(width: GlassBottomBarShape.centerGap),
              for (var i = half; i < widget.labels.length; i++) tab(i),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.index,
    required this.place,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final int index;
  final SpringController place;
  final bool selected;
  final VoidCallback onPressed;

  static final TextStyle _idle = AppText.tab.copyWith(shadows: glassTextShadows);
  static final TextStyle _active = AppText.weighted(
    _idle,
    FontWeight.w600,
  ).copyWith(color: AppColors.ink);

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: selected,
    semanticLabel: label,
    excludeSemantics: true,
    pressedScale: 0.94,
    borderRadius: AppRadii.pillBorder,
    child: Padding(
      // The label sits a little above the middle; the dot has the room below.
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ReadingDirection(
            child: AnimatedBuilder(
              animation: place,
              // Two weights cross-fade; the font itself is never animated.
              builder: (context, _) {
                final at = place.isAnimating ? place.value : place.target;
                final lit = (1 - (at - index).abs()).clamp(0.0, 1.0);
                return Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    Opacity(opacity: 1 - lit, child: _text(_idle)),
                    Opacity(opacity: lit, child: _text(_active)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _text(TextStyle style) =>
      Text(label, style: style, strutStyle: AppText.strut(style), maxLines: 1, softWrap: false);
}

/// The dot under the current tab. It stretches with its speed and goes out
/// while it passes below the add button.
class _DotPainter extends CustomPainter {
  const _DotPainter(this.place, this.count) : super(repaint: place);

  final SpringController place;
  final int count;

  static const double _size = 5;
  static const double _centerY = 44;

  @override
  void paint(Canvas canvas, Size size) {
    final value = place.value.clamp(0.0, count - 1.0);
    final from = value.floor();
    final to = math.min(from + 1, count - 1);
    final a = ShellTabBar.centerOf(from, count, size.width);
    final b = ShellTabBar.centerOf(to, count, size.width);
    final x = a + (b - a) * (value - from);

    const clear = GlassBottomBarShape.cradleRadius;
    final fromMiddle = (x - size.width / 2).abs();
    final alpha = ((fromMiddle - clear) / 12).clamp(0.0, 1.0);
    if (alpha == 0) return;
    final stretch = math.min(place.velocity.abs() * 1.1, 12.0);
    final rect = Rect.fromCenter(
      center: Offset(x, _centerY),
      width: _size + stretch,
      height: _size - stretch * 0.12,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(_size / 2)),
      Paint()..color = AppColors.ink.withValues(alpha: alpha),
    );
  }

  @override
  bool shouldRepaint(_DotPainter oldDelegate) =>
      oldDelegate.place != place || oldDelegate.count != count;
}
