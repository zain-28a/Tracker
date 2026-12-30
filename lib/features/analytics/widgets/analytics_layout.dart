import 'package:flutter/material.dart';

import '../../../core/theme/app_metrics.dart';
import '../../../ui/controls/controls.dart';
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
    this.order,
    this.sideFirst = false,
    this.foot,
    this.inShell = true,
    this.controller,
  });

  /// Spans both columns.
  final Widget top;

  /// The first column's blocks.
  final List<Widget> main;

  /// The second column's blocks, below [main] on a phone.
  final List<Widget> side;

  /// The blocks of [main] and [side] as they follow each other on a phone;
  /// [main] then [side] when `null`.
  final List<Widget>? order;

  /// Puts [side] in the first column.
  final bool sideFirst;

  /// Under everything, spanning both columns.
  final Widget? foot;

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
        final wide = constraints.maxWidth >= twoColumns && side.isNotEmpty && main.isNotEmpty;
        Widget half(List<Widget> blocks, int flex) => Expanded(
          flex: flex,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _spaced(blocks)),
        );
        final halves = <Widget>[half(main, 6), half(side, 5)];
        final column = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (wide) ...<Widget>[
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
                  sideFirst ? halves.last : halves.first,
                  const SizedBox(width: AppSpacing.xl),
                  sideFirst ? halves.first : halves.last,
                ],
              ),
            ] else ...<Widget>[
              top,
              const SizedBox(height: AppSpacing.md),
              ..._spaced(order ?? <Widget>[...main, ...side]),
            ],
            if (foot case final foot?) ...<Widget>[
              const SizedBox(height: AppSpacing.tileGap),
              foot,
            ],
          ],
        );
        return PageScroll(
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
