// The lasso: choosing strokes by a loop, and what is done with them.

import 'package:disciline/ui/ink/ink.dart';
import 'package:disciline/ui/ink/ink_smoother.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

InkStroke line(double x, double y, {int color = 0xFFFFFFFF, double length = 40}) => InkStroke(
  brush: InkBrush.pen,
  color: color,
  width: 2,
  points: <InkPoint>[for (var i = 0; i <= 8; i++) InkPoint(x + length * i / 8, y)],
);

void main() {
  late InkController ink;

  setUp(() {
    ink = InkController(
      document: InkDocument(
        pageHeight: 400,
        strokes: <InkStroke>[line(50, 50), line(60, 70), line(250, 60), line(80, 300)],
      ),
    )..tool = InkTool.lasso;
    ink.viewport.layout(const Size(400, 400));
    addTearDown(ink.dispose);
  });

  var time = Duration.zero;
  void drag(List<Offset> path) {
    InkSample at(Offset position) => InkSample(position, time += const Duration(milliseconds: 8));
    ink.beginStroke(at(path.first));
    path.skip(1).forEach((position) => ink.extendStroke(at(position)));
    ink.endStroke();
  }

  void circleBoth() =>
      drag(const <Offset>[Offset(30, 30), Offset(130, 30), Offset(130, 90), Offset(30, 90)]);

  List<double> tops() => <double>[
    for (final stroke in ink.document.value.strokes) stroke.top.roundToDouble(),
  ];

  test('a loop chooses what lies mostly inside, a tap what is under it', () {
    circleBoth();
    expect(ink.selectedStrokes, hasLength(2));
    expect(ink.canUndo, isFalse, reason: 'choosing changes nothing');
    drag(const <Offset>[Offset(270, 62), Offset(271, 62)]);
    expect(ink.selectedStrokes.single.left, 250);
    drag(const <Offset>[Offset(200, 200), Offset(201, 200)]);
    expect(ink.hasSelection, isFalse);
  });

  test('moving is one step to undo, and what is chosen stays so', () {
    circleBoth();
    final before = ink.document.value;
    drag(const <Offset>[Offset(75, 60), Offset(75, 80), Offset(75, 160)]);
    expect(tops(), <double>[150, 170, 60, 300]);
    expect(ink.selectedStrokes, hasLength(2));
    expect(ink.shownStrokes, hasLength(4));
    ink.undo();
    expect(ink.document.value, before);
    expect(ink.hasSelection, isFalse);
    ink.redo();
    expect(tops(), <double>[150, 170, 60, 300]);
  });

  test('while in the hand the strokes are off the page but not out of the document', () {
    circleBoth();
    ink
      ..beginStroke(const InkSample(Offset(75, 60), Duration.zero))
      ..extendStroke(const InkSample(Offset(75, 100), Duration(milliseconds: 8)));
    expect(ink.isInteracting, isTrue);
    expect(ink.shownStrokes, hasLength(2));
    expect(ink.document.value.strokes, hasLength(4));
    ink.cancelStroke();
    expect(ink.shownStrokes, hasLength(4));
    expect(tops(), <double>[50, 70, 60, 300]);
  });

  test('a corner resizes, line and all, around the corner opposite', () {
    circleBoth();
    final frame = ink.selection!;
    drag(<Offset>[
      frame.bottomRight,
      frame.bottomRight + const Offset(10, 6),
      frame.topLeft + Offset(frame.width * 2, frame.height * 2),
    ]);
    final wide = ink.selection!;
    expect(wide.width, closeTo(frame.width * 2, 1));
    expect(wide.topLeft.dx, closeTo(frame.left, 1));
    expect(ink.selectedStrokes.first.width, closeTo(4, 0.1));
  });

  test('nothing is moved or enlarged beyond the page', () {
    circleBoth();
    drag(const <Offset>[Offset(75, 60), Offset(75, 100), Offset(-400, 2000)]);
    expect(ink.selection!.left, greaterThanOrEqualTo(-0.1));
    expect(ink.selection!.bottom, lessThanOrEqualTo(400.1));
    final frame = ink.selection!;
    drag(<Offset>[frame.topRight, frame.topRight + const Offset(9, -9), const Offset(4000, -4000)]);
    expect(ink.selection!.right, lessThanOrEqualTo(400.5));
    expect(ink.selection!.top, greaterThanOrEqualTo(-0.5));
  });

  test('colour, delete and paste', () {
    circleBoth();
    final copied = ink.selectedStrokes;
    ink.recolorSelection(0xFF5CB8FF);
    expect(ink.selectedStrokes.map((stroke) => stroke.color).toSet(), <int>{0xFF5CB8FF});
    ink.deleteSelection();
    expect(tops(), <double>[60, 300]);
    ink.paste(copied, const Offset(200, 200));
    expect(ink.selectedStrokes, hasLength(2));
    expect(ink.selection!.center.dx, closeTo(200, 0.1));
    expect(ink.selection!.center.dy, closeTo(200, 0.1));
    for (var i = 0; i < 3; i++) {
      ink.undo();
    }
    expect(tops(), <double>[50, 70, 60, 300]);
    expect(ink.document.value.strokes.first.color, 0xFFFFFFFF);
    expect(ink.canUndo, isFalse);
  });

  test('another tool lets go of what was chosen', () {
    circleBoth();
    ink.tool = InkTool.pen;
    expect(ink.hasSelection, isFalse);
  });
}
