import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../ui/ink/ink.dart';

/// One thing that stands on the sheet of an open note: a line of text, a
/// picture, a drawing, the links below the title.
class SheetItem {
  /// Creates an item.
  const SheetItem(this.id, {required this.estimate, this.holdsInk = true});

  /// Its id.
  final String id;

  /// About how high it is, in sheet units, until it has been laid out.
  final double estimate;

  /// Whether ink drawn over the page can stand on it.
  final bool holdsInk;
}

/// Knows where everything on the sheet of an open note stands, in sheet units
/// from the top.
///
/// The list on screen lays out only what is near. What was once laid out is
/// remembered, and what never was is estimated; a line can only be put wrongly
/// while it is far below what is on screen.
class SheetLines extends ChangeNotifier {
  List<SheetItem> _items = const <SheetItem>[];
  final Map<String, double> _heights = <String, double>{};
  final Map<String, RenderMeasured> _boxes = <String, RenderMeasured>{};
  Map<String, int>? _tops;
  double _unit = 1;
  bool _disposed = false;

  /// The canvas the ink over the page is drawn on, once it is there.
  RenderBox? Function()? canvas;

  /// The items, from the top.
  List<SheetItem> get items => _items;
  set items(List<SheetItem> value) {
    if (listEquals(<String>[for (final i in value) i.id], <String>[for (final i in _items) i.id])) {
      // Estimates may still have become better.
      _items = value;
      return;
    }
    _items = value;
    final ids = <String>{for (final item in value) item.id};
    _heights.removeWhere((id, _) => !ids.contains(id));
    _moved();
  }

  /// How many pixels, as the list counts them, one sheet unit takes. When it
  /// changes, nothing measured holds any more.
  set unit(double value) {
    if (value == _unit) return;
    _unit = value;
    _heights.clear();
    _moved();
  }

  /// A drawing whose height is known without layout has changed it.
  void _moved() {
    _tops = null;
    if (!_disposed) notifyListeners();
  }

  /// Says that something moved as a whole, as when the note is scrolled.
  void beat() {
    if (!_disposed) notifyListeners();
  }

  void _measured(String id, double pixels) {
    final height = pixels / _unit;
    if (_heights[id] == height) return;
    _heights[id] = height;
    _moved();
  }

  /// The height of the item [id].
  double heightOf(String id) =>
      _heights[id] ?? _items.where((item) => item.id == id).firstOrNull?.estimate ?? 0;

  /// The top of every item in quanta of ink. It is a new map whenever anything
  /// moved.
  Map<String, int> get tops {
    final known = _tops;
    if (known != null) return known;
    final tops = <String, int>{};
    var at = 0.0;
    for (final item in _items) {
      tops[item.id] = InkStroke.quantaOf(at);
      at += _heights[item.id] ?? item.estimate;
    }
    return _tops = tops;
  }

  /// The top of the item [id] in sheet units, or `null` when there is none.
  double? topOf(String id) => switch (tops[id]) {
    final int top => top * InkStroke.quantum,
    null => null,
  };

  /// The item at [y] sheet units from the top: the last one that begins above.
  SheetItem? itemAt(double y, {bool Function(SheetItem item)? where}) {
    SheetItem? found;
    for (final item in _items) {
      if (found != null && topOf(item.id)! > y) break;
      if (where?.call(item) ?? true) found = item;
    }
    return found;
  }

  /// The box of the item [id], when the list has it on screen or close by.
  RenderBox? boxOf(String id) => switch (_boxes[id]) {
    final box? when box.isInView => box,
    _ => null,
  };

  /// Where the top of the sheet is on the [canvas] now, in the canvas's pixels.
  Offset get origin {
    final canvas = this.canvas?.call();
    if (canvas == null || !canvas.attached || !canvas.hasSize) return Offset.zero;
    for (final MapEntry(key: id, value: box) in _boxes.entries) {
      final top = topOf(id);
      if (top == null || !box.isInView) continue;
      final at = canvas.globalToLocal(box.localToGlobal(Offset.zero));
      return Offset(0, at.dy - top * _unit);
    }
    return Offset.zero;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Tells [lines] how high the item [id] is, whenever it is laid out.
class Measured extends SingleChildRenderObjectWidget {
  /// Creates the widget.
  const Measured({super.key, required this.lines, required this.id, required super.child});

  /// Who is told.
  final SheetLines lines;

  /// The item.
  final String id;

  @override
  RenderMeasured createRenderObject(BuildContext context) => RenderMeasured(lines, id);

  @override
  void updateRenderObject(BuildContext context, RenderMeasured renderObject) =>
      renderObject.update(lines, id);
}

/// The render object of [Measured].
class RenderMeasured extends RenderProxyBox {
  /// Creates the render object.
  RenderMeasured(this._lines, this._id);

  SheetLines _lines;
  String _id;

  /// Takes another item.
  void update(SheetLines lines, String id) {
    if (lines == _lines && id == _id) return;
    _leave();
    _lines = lines;
    _id = id;
    if (attached) _lines._boxes[_id] = this;
    markNeedsLayout();
  }

  void _leave() {
    if (_lines._boxes[_id] == this) _lines._boxes.remove(_id);
  }

  /// Whether the list has it in its place, rather than only keeping it alive.
  bool get isInView => isInList(this);

  /// Whether [box] is laid out in a list that has it in its place.
  static bool isInList(RenderBox box) {
    if (!box.attached || !box.hasSize) return false;
    RenderObject? node = box;
    while (node != null) {
      final data = node.parentData;
      if (data is SliverMultiBoxAdaptorParentData) {
        return !data.keptAlive && data.layoutOffset != null;
      }
      node = node.parent;
    }
    return true;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _lines._boxes[_id] = this;
  }

  @override
  void detach() {
    _leave();
    super.detach();
  }

  @override
  void performLayout() {
    super.performLayout();
    _lines._measured(_id, size.height);
  }
}
