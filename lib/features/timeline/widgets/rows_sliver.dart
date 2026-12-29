import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../timeline_rows.dart';

/// The rows of the list, laid out from [AgendaRows]' own arithmetic.
///
/// The framework's sliver for rows of two heights adds them up from the first
/// one several times a frame; far down a year of rows that is most of the
/// frame. Here every question is a search or a product.
class RowsSliver extends SliverVariedExtentList {
  /// Creates the sliver over [rows].
  RowsSliver({super.key, required this.rows, required IndexedWidgetBuilder itemBuilder})
    : super(
        delegate: SliverChildBuilderDelegate(itemBuilder, childCount: rows.rows.length),
        itemExtentBuilder: (i, _) => i < rows.rows.length ? rows.extentOf(i) : null,
      );

  /// The rows.
  final AgendaRows rows;

  @override
  RenderSliverVariedExtentList createRenderObject(BuildContext context) => _RenderRows(
    childManager: context as SliverMultiBoxAdaptorElement,
    itemExtentBuilder: itemExtentBuilder,
    rows: rows,
  );

  @override
  void updateRenderObject(BuildContext context, RenderSliverVariedExtentList renderObject) {
    super.updateRenderObject(context, renderObject);
    (renderObject as _RenderRows).rows = rows;
  }
}

class _RenderRows extends RenderSliverVariedExtentList {
  _RenderRows({required super.childManager, required super.itemExtentBuilder, required this._rows});

  AgendaRows _rows;
  set rows(AgendaRows value) {
    if (identical(value, _rows)) return;
    _rows = value;
    markNeedsLayout();
  }

  @override
  double indexToLayoutOffset(double itemExtent, int index) =>
      index >= _rows.rows.length ? _rows.height : _rows.topOf(index);

  @override
  int getMinChildIndexForScrollOffset(double scrollOffset, double itemExtent) =>
      _rows.indexAt(scrollOffset);

  @override
  int getMaxChildIndexForScrollOffset(double scrollOffset, double itemExtent) =>
      _rows.indexAt(scrollOffset);

  @override
  double computeMaxScrollOffset(SliverConstraints constraints, double itemExtent) => _rows.height;
}
