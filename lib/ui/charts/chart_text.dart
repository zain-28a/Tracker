import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../depth/surface_painting.dart';
import 'chart_layout.dart';

/// How the painters of a chart set text: the reading direction of the
/// language and the user's text size.
@immutable
class ChartTextSetting {
  /// Creates a setting.
  const ChartTextSetting({required this.direction, required this.scaler});

  /// The reading direction of the labels. The geometry stays left to right.
  final TextDirection direction;

  /// The user's text size.
  final TextScaler scaler;

  /// The style of axis labels.
  static final TextStyle axis = AppText.figureSmall;

  /// Lays out [span] on one line. The caller disposes the painter.
  TextPainter layout(InlineSpan span, {double maxWidth = double.infinity}) => TextPainter(
    text: span,
    textDirection: direction,
    textScaler: scaler,
    maxLines: 1,
    ellipsis: '\u2026',
  )..layout(maxWidth: maxWidth);

  /// The size of [text] set as an axis label.
  Size measureAxis(String text) {
    final painter = layout(TextSpan(text: text, style: axis));
    final size = painter.size;
    painter.dispose();
    return size;
  }

  /// Paints an axis label with its top left corner where [place] puts it.
  void paintAxis(
    Canvas canvas,
    String text,
    Offset Function(Size size) place, {
    double opacity = 1,
  }) {
    if (text.isEmpty || opacity <= 0) return;
    final style = opacity >= 1
        ? axis
        : axis.copyWith(color: axis.color!.withValues(alpha: axis.color!.a * opacity));
    final painter = layout(TextSpan(text: text, style: style));
    painter.paint(canvas, place(painter.size));
    painter.dispose();
  }

  @override
  bool operator ==(Object other) =>
      other is ChartTextSetting && other.direction == direction && other.scaler == scaler;

  @override
  int get hashCode => Object.hash(direction, scaler);
}

/// The small raised capsule that names the inspected mark: its label and its
/// value on one line.
abstract final class ChartBubble {
  static const double _padX = 10;
  static const double _padY = 4;

  /// The space between the bubble and what it points at.
  static const double gap = 6;

  static final TextStyle _label = AppText.meta.copyWith(height: 1.3);
  static final TextStyle _value = AppText.weighted(
    AppText.figureSmall,
    FontWeight.w600,
  ).copyWith(fontSize: 12.5, height: 1.3, color: AppColors.ink);

  /// Keeps a figure such as 68% whole beside Arabic text (first strong
  /// isolate, so an Arabic value still reads right to left).
  static String _isolate(String text) => '\u2068$text\u2069';

  /// The height of a bubble at the user's text size.
  static double heightFor(ChartTextSetting text) {
    final painter = text.layout(TextSpan(text: '0', style: _label));
    final height = painter.height + _padY * 2;
    painter.dispose();
    return height.ceilToDouble();
  }

  /// Paints a bubble centred on [centerX], its top at [top], kept inside
  /// [width]. Returns where it was drawn.
  static Rect paint(
    Canvas canvas, {
    required ChartTextSetting text,
    required String label,
    required String value,
    required double centerX,
    required double top,
    required double width,
    double opacity = 1,
  }) {
    final painter = text.layout(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(text: _isolate(label), style: _label),
          if (label.isNotEmpty && value.isNotEmpty) TextSpan(text: '   ', style: _label),
          TextSpan(text: _isolate(value), style: _value),
        ],
      ),
      maxWidth: width <= _padX * 2 ? 0 : width - _padX * 2,
    );
    final size = Size(painter.width + _padX * 2, heightFor(text));
    final rect = Offset(clampedLeft(centerX, size.width, width), top) & size;
    final fades = opacity < 1;
    if (fades) {
      canvas.saveLayer(
        rect.inflate(8), // room for its shadow
        Paint()..color = const Color(0xFF000000).withValues(alpha: opacity.clamp(0.0, 1.0)),
      );
    }
    drawRaised(canvas, rect, size.height / 2, RaisedStyle.dark);
    painter.paint(canvas, Offset(rect.left + _padX, rect.top + (size.height - painter.height) / 2));
    painter.dispose();
    if (fades) canvas.restore();
    return rect;
  }
}
