import 'package:flutter/widgets.dart';

import 'ink_document.dart';
import 'ink_outline.dart';
import 'ink_painters.dart';
import 'ink_style.dart';

/// A still picture of a drawing, for lists and for a note that is not being
/// drawn on.
///
/// It takes the page's proportions at the width it is given; [maxHeight]
/// cuts it off at the bottom. It holds no pictures of its own.
class InkPreview extends StatelessWidget {
  /// Shows [document].
  const InkPreview({
    super.key,
    required this.document,
    required this.semanticLabel,
    this.maxHeight = double.infinity,
  });

  /// The drawing.
  final InkDocument document;

  /// What a screen reader calls it, in the user's language.
  final String semanticLabel;

  /// The greatest height to take.
  final double maxHeight;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: semanticLabel,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = width * document.pageHeight / document.pageWidth;
          return ClipRect(
            child: RepaintBoundary(
              child: CustomPaint(
                size: constraints.constrain(Size(width, height)),
                painter: _PreviewPainter(document, MediaQuery.devicePixelRatioOf(context)),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter(this.document, this.devicePixelRatio);

  final InkDocument document;
  final double devicePixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / document.pageWidth;
    paintInkPage(
      canvas,
      document: document,
      offset: Offset.zero,
      scale: scale,
      view: size,
      devicePixelRatio: devicePixelRatio,
    );
    final visible = Offset.zero & size / scale;
    canvas
      ..clipRect(Offset.zero & size)
      ..scale(scale);
    for (final stroke in document.strokes) {
      if (!visible.overlaps(stroke.paintBounds)) continue;
      canvas.drawPath(stroke.buildOutline(), InkStyle.paintOf(stroke.brush, stroke.color));
    }
  }

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) =>
      oldDelegate.document != document || oldDelegate.devicePixelRatio != devicePixelRatio;
}
