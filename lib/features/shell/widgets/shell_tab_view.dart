import 'package:flutter/widgets.dart';

import '../../../core/motion/app_curves.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';

/// Shows one tab at a time. A tab is built on its first visit and kept alive
/// afterwards, scroll position included.
///
/// Tabs change along a shared horizontal axis that matches the bar: going to
/// a tab further right moves the content left. The old screen is gone before
/// the new one shows, and each screen has its own spring, so changing tabs
/// again half way carries on from what is on screen.
class ShellTabView extends StatefulWidget {
  /// Creates the view.
  const ShellTabView({super.key, required this.index, required this.count, required this.builder});

  /// The tab to show.
  final int index;

  /// How many tabs there are.
  final int count;

  /// Builds the screen of a tab.
  final IndexedWidgetBuilder builder;

  @override
  State<ShellTabView> createState() => _ShellTabViewState();
}

class _ShellTabViewState extends State<ShellTabView> with TickerProviderStateMixin {
  final Map<int, _TabMotion> _visited = <int, _TabMotion>{};

  @override
  void initState() {
    super.initState();
    _visited[widget.index] = _TabMotion(this, value: 1);
  }

  @override
  void didUpdateWidget(ShellTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    final policy = MotionPolicy.of(context);
    final ahead = widget.index > oldWidget.index ? 1.0 : -1.0;
    final entering = _visited[widget.index] ??= _TabMotion(this, value: 0);
    final leaving = _visited[oldWidget.index]!;
    // A screen caught in mid-flight keeps the side it is on.
    if (entering.at <= 0) entering.side = ahead;
    if (leaving.at >= 1) leaving.side = -ahead;
    entering.presence.animateTo(1, policy: policy);
    leaving.presence.animateTo(0, policy: policy);
  }

  @override
  void dispose() {
    for (final tab in _visited.values) {
      tab.presence.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = MotionPolicy.of(context).allowsSpatial;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        for (var i = 0; i < widget.count; i++)
          if (_visited[i] case final tab?)
            KeyedSubtree(
              key: ValueKey<int>(i),
              child: _TabPage(
                motion: tab,
                selected: i == widget.index,
                slides: slides,
                child: widget.builder(context, i),
              ),
            ),
      ],
    );
  }
}

class _TabMotion {
  _TabMotion(TickerProvider vsync, {required double value})
    : presence = SpringController(vsync: vsync, value: value, spring: AppSprings.snappy);

  /// 0 away, 1 in place.
  final SpringController presence;

  /// The presence within 0 to 1. A spring stops within a hair of its target;
  /// this lands on it, so a screen at rest needs no layer of its own.
  double get at => presence.isAnimating ? presence.value.clamp(0.0, 1.0) : presence.target;

  /// Which side the screen comes from or leaves to: 1 right, -1 left.
  double side = 1;
}

class _TabPage extends StatelessWidget {
  const _TabPage({
    required this.motion,
    required this.selected,
    required this.slides,
    required this.child,
  });

  final _TabMotion motion;
  final bool selected;
  final bool slides;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: motion.presence,
    child: RepaintBoundary(child: child),
    builder: (context, child) {
      final p = motion.at;
      // Both screens pass one half together, so they never show through each
      // other.
      final opacity = ((p - 0.5) * 2).clamp(0.0, 1.0);
      return Offstage(
        offstage: !selected && opacity == 0,
        child: TickerMode(
          enabled: selected,
          child: ExcludeFocus(
            excluding: !selected,
            child: ExcludeSemantics(
              excluding: !selected,
              child: IgnorePointer(
                ignoring: !selected,
                child: Transform.translate(
                  offset: Offset(slides ? motion.side * AppCurves.swapSlide * (1 - p) : 0, 0),
                  child: Opacity(opacity: opacity, child: child),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
