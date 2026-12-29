import 'dart:collection';

import 'package:flutter/painting.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../scene/timeline_text.dart';

/// Laid out lines of text, kept between frames.
///
/// Shaping Arabic is the dearest thing the timeline does per frame, so every
/// line is shaped once and reused while it is on screen; the least recently
/// used ones are let go.
class TimelineTextCache implements TimelineTextMeasurer {
  /// Creates a cache for one text direction and text size.
  TimelineTextCache({required this.direction, this.scaler = TextScaler.noScaling});

  /// The reading direction of the language.
  final TextDirection direction;

  /// The user's text size.
  final TextScaler scaler;

  static const int _capacity = 480;

  /// Opacities are rounded to this many steps, so that a fade does not shape
  /// a line again on every frame.
  static const int _opacitySteps = 12;

  final LinkedHashMap<(TimelineText, int), TextPainter> _painters = LinkedHashMap();
  final Map<TimelineTextRole, double> _heights = {};

  /// The line [text] at [opacity], ready to paint. Null when it would be
  /// invisible.
  TextPainter? painter(TimelineText text, double opacity) {
    final step = (opacity.clamp(0.0, 1.0) * _opacitySteps).round();
    return step == 0 ? null : _painter(text, step);
  }

  @override
  double widthOf(TimelineText text) => _painter(text, _opacitySteps).width.ceilToDouble();

  @override
  double heightOf(TimelineTextRole role) =>
      _heights.putIfAbsent(role, () => _painter(TimelineText(role, '0'), _opacitySteps).height);

  /// Frees everything.
  void dispose() {
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }

  TextPainter _painter(TimelineText text, int step) {
    final key = (text, step);
    final kept = _painters.remove(key);
    if (kept != null) return _painters[key] = kept;
    if (_painters.length >= _capacity) {
      _painters.remove(_painters.keys.first)!.dispose();
    }
    final opacity = step / _opacitySteps;
    final style = _style(text.role);
    TextStyle shown(TextStyle style, Color color) =>
        style.copyWith(color: color.withValues(alpha: color.a * opacity));
    final secondary = text.secondary;
    final painter = TextPainter(
      text: TextSpan(
        // Isolated, so that an Arabic title inside an English line (or the
        // other way round) does not reorder what stands beside it.
        text: '\u2068${text.text}\u2069',
        style: shown(style, text.color ?? style.color!),
        children: [
          if (secondary != null)
            TextSpan(
              text: '  \u2068$secondary\u2069',
              style: shown(
                AppText.weighted(style, FontWeight.w400).copyWith(fontSize: style.fontSize! - 1.5),
                AppColors.muted,
              ),
            ),
        ],
      ),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
      ellipsis: '…',
      strutStyle: AppText.strut(style),
    )..layout(maxWidth: text.maxWidth);
    return _painters[key] = painter;
  }

  static TextStyle _style(TimelineTextRole role) => _styles[role]!;

  static final Map<TimelineTextRole, TextStyle> _styles = {
    TimelineTextRole.axis: AppText.figureSmall.copyWith(fontSize: 11.5),
    TimelineTextRole.context: AppText.weighted(AppText.rowTitle, FontWeight.w600),
    TimelineTextRole.title: AppText.weighted(
      AppText.rowTitle,
      FontWeight.w600,
    ).copyWith(fontSize: 13.5, height: 1.45),
    TimelineTextRole.meta: AppText.meta.copyWith(fontSize: 11.5),
    TimelineTextRole.span: AppText.weighted(AppText.meta, FontWeight.w600).copyWith(fontSize: 11.5),
    TimelineTextRole.count: AppText.weighted(
      AppText.figureSmall,
      FontWeight.w700,
    ).copyWith(fontSize: 11.5, height: 1),
    TimelineTextRole.chip: AppText.weighted(
      AppText.figureSmall,
      FontWeight.w700,
    ).copyWith(fontSize: 11.5, color: AppColors.onWhite),
    TimelineTextRole.pill: AppText.weighted(AppText.chip, FontWeight.w600).copyWith(fontSize: 12.5),
  };
}
