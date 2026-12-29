import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../../core/theme/app_metrics.dart';
import '../../../../../core/theme/app_typography.dart';

/// A heading and the choices under it.
class MarkSection {
  /// Creates a section.
  const MarkSection({this.title, required this.count, required this.cell});

  /// The heading; none when `null`.
  final String? title;

  /// How many choices there are.
  final int count;

  /// Builds the choice at an index.
  final Widget Function(BuildContext context, int index) cell;
}

/// Sections of choices in columns. Rows are built as they come into view, and
/// all have known heights, so any section can be jumped to at once.
class MarkGrid extends StatelessWidget {
  /// Creates the grid. It scrolls with the sheet around it.
  const MarkGrid({
    super.key,
    required this.sections,
    required this.columns,
    this.lastReachesTop = false,
  });

  /// Whether the last section can be scrolled up to the top, like the others.
  final bool lastReachesTop;

  /// The sections, top to bottom.
  final List<MarkSection> sections;

  /// How many choices lie side by side.
  final int columns;

  /// The height of a heading.
  static const double headingHeight = 40;

  /// The height of a row of choices.
  static const double rowHeight = 56;

  /// How many choices fit side by side in [width].
  static int columnsFor(double width) => (width / 56).floor().clamp(4, 12);

  static double _heightOf(MarkSection section, int columns) =>
      (section.title == null ? 0 : headingHeight) + (section.count / columns).ceil() * rowHeight;

  /// Where the section at [index] begins.
  static double offsetOf(List<MarkSection> sections, int index, int columns) =>
      <double>[for (final section in sections.take(index)) _heightOf(section, columns)]
          .fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    // Every row: its section, and the index of its first choice or -1 for a
    // heading.
    final rows = <(MarkSection, int)>[
      for (final section in sections) ...<(MarkSection, int)>[
        if (section.title != null) (section, -1),
        for (var i = 0; i < section.count; i += columns) (section, i),
      ],
    ];
    return LayoutBuilder(
      builder: (context, constraints) => _list(
        rows,
        !lastReachesTop || sections.isEmpty
            ? AppSpacing.xl
            : math.max(AppSpacing.xl, constraints.maxHeight - _heightOf(sections.last, columns)),
      ),
    );
  }

  Widget _list(List<(MarkSection, int)> rows, double room) {
    return CustomScrollView(
      primary: true,
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: <Widget>[
        SliverVariedExtentList.builder(
          itemCount: rows.length,
          itemExtentBuilder: (index, _) =>
              index >= rows.length ? null : (rows[index].$2 < 0 ? headingHeight : rowHeight),
          itemBuilder: (context, index) {
            final (section, first) = rows[index];
            if (first < 0) return _Heading(section.title!);
            return Row(
              children: <Widget>[
                for (var i = first; i < first + columns; i++)
                  Expanded(
                    child: i < section.count ? section.cell(context, i) : const SizedBox.shrink(),
                  ),
              ],
            );
          },
        ),
        SliverPadding(padding: EdgeInsets.only(bottom: room)),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.bottomStart,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.sm, 0, AppSpacing.sm, AppSpacing.xs),
      child: Semantics(header: true, child: Text(title, style: AppText.caption)),
    ),
  );
}
