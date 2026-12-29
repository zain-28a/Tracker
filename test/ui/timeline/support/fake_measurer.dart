import 'dart:math' as math;

import 'package:disciline/ui/timeline/scene/timeline_text.dart';

/// Measures text by its length, so that layout tests need no fonts.
class FakeMeasurer implements TimelineTextMeasurer {
  /// Creates a measurer at a text size of [scale].
  const FakeMeasurer([this.scale = 1]);

  /// The text size.
  final double scale;

  @override
  double widthOf(TimelineText text) {
    final perLetter = switch (text.role) {
      TimelineTextRole.context => 8.0,
      TimelineTextRole.title || TimelineTextRole.pill => 7.4,
      _ => 6.4,
    };
    final letters = text.text.length + (text.secondary == null ? 0 : text.secondary!.length + 2);
    return math.min(letters * perLetter * scale, text.maxWidth).ceilToDouble();
  }

  @override
  double heightOf(TimelineTextRole role) =>
      scale *
      switch (role) {
        TimelineTextRole.context => 22,
        TimelineTextRole.title => 20,
        TimelineTextRole.count => 12,
        _ => 17,
      };
}
