import 'package:flutter/material.dart';

import '../../../core/motion/motion_policy.dart';
import '../../../core/theme/app_metrics.dart';
import '../../shell/shell_metrics.dart';

/// The frame of both analytics pages: blocks in one column on a phone, and
/// in two beside each other when there is room, clear of the floating bars.
class AnalyticsLayout extends StatelessWidget {
  /// Creates the frame.
  const AnalyticsLayout({
    super.key,
    required this.top,
    required this.main,
    this.side = const <Widget>[],
    this.inShell = true,
    this.controller,
  });

  /// Spans both columns.
  final Widget top;

  /// The first column's blocks.
  final List<Widget> main;

  /// The second column's blocks, below [main] on a phone.
  final List<Widget> side;

  /// Whether this is a tab of the app's shell, whose bars float over it. A
  /// page of its own has only a top bar.
  final bool inShell;

  /// The scroll position. A tab leaves it out and scrolls with the shell's.
  final ScrollController? controller;

  /// The width from which two columns fit.
  static const double twoColumns = 820;

  static const double _maxSingle = 560;

  static List<Widget> _spaced(List<Widget> blocks) => <Widget>[
    for (final (i, block) in blocks.indexed) ...<Widget>[
      if (i > 0) const SizedBox(height: AppSpacing.tileGap),
      block,
    ],
  ];

  static EdgeInsets _pagePadding(BuildContext context, double width) {
    final bars = ShellMetrics.scrollPadding(context, width);
    final bottom = MediaQuery.viewPaddingOf(context).bottom + AppSpacing.xl;
    return EdgeInsets.fromLTRB(bars.left, bars.top, bars.right, bottom);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= twoColumns && side.isNotEmpty;
        final column = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: wide
              ? <Widget>[
                  Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: _maxSingle),
                      child: top,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _spaced(main),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _spaced(side),
                        ),
                      ),
                    ],
                  ),
                ]
              : <Widget>[
                  top,
                  const SizedBox(height: AppSpacing.md),
                  ..._spaced(<Widget>[...main, ...side]),
                ],
        );
        return SingleChildScrollView(
          controller: controller,
          primary: controller == null,
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: inShell
              ? ShellMetrics.scrollPadding(context, constraints.maxWidth)
              : _pagePadding(context, constraints.maxWidth),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? double.infinity : _maxSingle),
              child: column,
            ),
          ),
        );
      },
    );
  }
}

/// A page push that only cross-fades when motion is reduced.
class AnalyticsPageRoute<T> extends MaterialPageRoute<T> {
  /// Creates the route.
  AnalyticsPageRoute({required super.builder});

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => MotionPolicy.of(context).allowsSpatial
      ? super.buildTransitions(context, animation, secondaryAnimation, child)
      : FadeTransition(opacity: animation, child: child);
}
