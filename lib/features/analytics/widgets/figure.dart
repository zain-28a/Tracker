import 'package:flutter/widgets.dart';

import '../../../core/direction.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../logic/analytics_text.dart';

/// One rolling number of a [Figure] and the unit after it.
@immutable
class FigurePart {
  /// Creates a part.
  const FigurePart(this.value, {this.unit = '', this.format = AppFormat.number, this.minutes});

  /// The number.
  final num value;

  /// Small text after the number.
  final String unit;

  /// Shown after the number and a colon, when the number is an hour.
  final int? minutes;

  /// Writes the number.
  final String Function(num value) format;
}

/// A rolling figure with its units: `74 %`, `3 h 20 min`, `7:05 AM`.
///
/// The parts follow the reading direction, as the text around them does; the
/// digits of each number always run left to right.
class Figure extends StatelessWidget {
  /// Creates a figure from [parts].
  const Figure({
    super.key,
    required this.parts,
    required this.semanticLabel,
    this.style,
    this.unitStyle,
    this.scrubbing = false,
    this.rollIn = false,
  });

  /// A length of time in [seconds].
  factory Figure.duration(
    AnalyticsText text,
    num seconds, {
    TextStyle? style,
    TextStyle? unitStyle,
    bool scrubbing = false,
    bool rollIn = false,
  }) {
    final minutes = (seconds / 60).round();
    final hours = minutes ~/ 60;
    return Figure(
      semanticLabel: text.duration(seconds),
      style: style,
      unitStyle: unitStyle,
      scrubbing: scrubbing,
      rollIn: rollIn,
      parts: <FigurePart>[
        if (hours > 0) FigurePart(hours, unit: text.l10n.unitHourShort),
        if (minutes % 60 > 0 || hours == 0)
          FigurePart(minutes % 60, unit: text.l10n.unitMinuteShort),
      ],
    );
  }

  /// A clock time in [minutes] since midnight.
  factory Figure.clock(
    AnalyticsText text,
    num minutes, {
    TextStyle? style,
    TextStyle? unitStyle,
    bool scrubbing = false,
  }) => Figure(
    semanticLabel: text.clock(minutes),
    style: style,
    unitStyle: unitStyle,
    scrubbing: scrubbing,
    parts: <FigurePart>[
      FigurePart(
        text.clockHour(minutes),
        minutes: minutes.round() % 60,
        unit: text.dayHalf(minutes),
      ),
    ],
  );

  static String _twoDigits(num value) => '$value'.padLeft(2, '0');

  /// The numbers, first to last.
  final List<FigurePart> parts;

  /// The whole figure in words.
  final String semanticLabel;

  /// The look of the numbers.
  final TextStyle? style;

  /// The look of the units.
  final TextStyle? unitStyle;

  /// Whether a finger is moving over the chart: the digits change at once.
  final bool scrubbing;

  /// Whether the numbers roll up from zero when first shown.
  final bool rollIn;

  Widget _number(num value, String Function(num) format, TextStyle style) => RollingNumber(
    value: value,
    format: format,
    style: style,
    scrubbing: scrubbing,
    rollFrom: rollIn ? 0 : null,
  );

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? AppText.figureMedium;
    final unitStyle = this.unitStyle ?? AppText.caption;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            for (final (i, part) in parts.indexed) ...<Widget>[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              GeometryLtr(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    _number(part.value, part.format, style),
                    if (part.minutes case final minutes?) ...<Widget>[
                      Text(':', style: style),
                      _number(minutes, _twoDigits, style),
                    ],
                  ],
                ),
              ),
              if (part.unit.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 5),
                  child: Text(part.unit, style: unitStyle),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small tile with a caption over a figure.
class FigureTile extends StatelessWidget {
  /// Creates a tile.
  const FigureTile({super.key, required this.caption, required this.figure});

  /// What the figure is.
  final String caption;

  /// The figure.
  final Widget figure;

  @override
  Widget build(BuildContext context) => DepthTile(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(caption, style: AppText.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: AppSpacing.sm),
            figure,
          ],
        ),
      ),
    ),
  );
}
