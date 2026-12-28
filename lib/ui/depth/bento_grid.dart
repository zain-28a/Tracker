import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/app_metrics.dart';

/// How much of a phone row a bento tile takes.
enum BentoSpan {
  /// Half the row: two of them sit side by side.
  half,

  /// The whole row on a phone, half or a third of one on wider screens.
  full,
}

/// One tile of a [BentoGrid].
class BentoItem extends ParentDataWidget<BentoParentData> {
  /// A tile that takes a whole phone row.
  const BentoItem.full({super.key, required super.child}) : span = BentoSpan.full;

  /// A tile that takes half a phone row.
  const BentoItem.half({super.key, required super.child}) : span = BentoSpan.half;

  /// The width of the tile.
  final BentoSpan span;

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as BentoParentData;
    if (data.span == span) return;
    data.span = span;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => BentoGrid;
}

/// Layout data of a tile in a [BentoGrid].
class BentoParentData extends ContainerBoxParentData<RenderBox> {
  /// The width the tile asked for.
  BentoSpan span = BentoSpan.full;
}

/// Rows of full and half tiles with the mock's even gap.
///
/// Tiles fill rows in order, starting at the reading side, and every tile in
/// a row takes the height of the tallest. A row that would leave a hole gives
/// the space to its last tile. From [mediumWidth] a full tile takes half a
/// row and from [wideWidth] a third, so the laptop version shows more tiles
/// rather than stretched ones.
class BentoGrid extends MultiChildRenderObjectWidget {
  /// Lays out [children], usually [BentoItem]s; a bare widget counts as full.
  const BentoGrid({super.key, required super.children, this.gap = AppSpacing.tileGap});

  /// The space between tiles, both ways.
  final double gap;

  /// The narrowest grid that puts two full tiles in a row.
  static const double mediumWidth = 640;

  /// The narrowest grid that puts three full tiles in a row.
  static const double wideWidth = 1040;

  /// How many half tiles fit in a row [width] wide.
  static int unitsFor(double width) {
    if (width >= wideWidth) return 6;
    return width >= mediumWidth ? 4 : 2;
  }

  @override
  RenderBentoGrid createRenderObject(BuildContext context) =>
      RenderBentoGrid(gap: gap, textDirection: Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderBentoGrid renderObject) => renderObject
    ..gap = gap
    ..textDirection = Directionality.of(context);
}

/// The render object of a [BentoGrid].
class RenderBentoGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, BentoParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, BentoParentData> {
  /// Creates the grid.
  RenderBentoGrid({required this._gap, required this._textDirection});

  double _gap;

  /// The space between tiles.
  double get gap => _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;

  /// The side the first tile of a row sits on.
  TextDirection get textDirection => _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! BentoParentData) child.parentData = BentoParentData();
  }

  /// The tiles in rows, each with its final width in units.
  List<List<(RenderBox, int)>> _rows(int units) {
    final rows = <List<(RenderBox, int)>>[];
    var row = <(RenderBox, int)>[];
    var used = 0;
    void close() {
      if (row.isEmpty) return;
      final (last, width) = row.removeLast();
      row.add((last, width + units - used));
      rows.add(row);
      row = <(RenderBox, int)>[];
      used = 0;
    }

    for (final child in getChildrenAsList()) {
      final span = (child.parentData! as BentoParentData).span == BentoSpan.full ? 2 : 1;
      if (used + span > units) close();
      row.add((child, span));
      used += span;
    }
    close();
    return rows;
  }

  Size _layout(BoxConstraints constraints, {required bool dry}) {
    assert(constraints.hasBoundedWidth, 'A BentoGrid needs a bounded width.');
    final width = constraints.maxWidth;
    final units = BentoGrid.unitsFor(width);
    final unit = math.max(0.0, (width - gap * (units - 1)) / units);
    var y = 0.0;
    for (final row in _rows(units)) {
      if (y > 0) y += gap;
      double widthOf(int span) => unit * span + gap * (span - 1);

      var height = 0.0;
      for (final (child, span) in row) {
        final loose = BoxConstraints.tightFor(width: widthOf(span));
        if (dry) {
          height = math.max(height, child.getDryLayout(loose).height);
        } else {
          child.layout(loose, parentUsesSize: true);
          height = math.max(height, child.size.height);
        }
      }
      if (!dry) {
        var x = 0.0;
        for (final (child, span) in row) {
          final w = widthOf(span);
          if (child.size.height != height) {
            child.layout(BoxConstraints.tightFor(width: w, height: height), parentUsesSize: true);
          }
          final left = textDirection == TextDirection.ltr ? x : width - x - w;
          (child.parentData! as BentoParentData).offset = Offset(left, y);
          x += w + gap;
        }
      }
      y += height;
    }
    return constraints.constrain(Size(width, y));
  }

  @override
  void performLayout() => size = _layout(constraints, dry: false);

  @override
  Size computeDryLayout(BoxConstraints constraints) => _layout(constraints, dry: true);

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;

  @override
  double computeMinIntrinsicHeight(double width) => computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      width.isFinite ? getDryLayout(BoxConstraints.tightFor(width: width)).height : 0;

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
