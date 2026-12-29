import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import 'ring_progress.dart';

/// One day of [WeekRings].
class RingDay {
  /// Creates a day.
  const RingDay({required this.label, required this.value, this.isCurrent = false});

  /// The short name of the day, in the language of the screen.
  final String label;

  /// How full its ring is, 0 to 1, or `null` when there is nothing to show.
  final double? value;

  /// Whether it is today.
  final bool isCurrent;
}

/// The days of a week as small rings, left to right.
///
/// It stands in for the line chart while there are too few days for a line:
/// the empty rings are cut into the tile and wait to be filled.
class WeekRings extends StatelessWidget {
  /// Creates the row.
  const WeekRings({super.key, required this.days, required this.semanticLabel});

  /// The days, oldest first.
  final List<RingDay> days;

  /// What assistive technology reads for the whole row.
  final String semanticLabel;

  /// The fewest days of a week that make a line. One is a dot, and two or
  /// three are a lone slope at the edge of an empty chart.
  static const int daysForLine = 5;

  static const double _largest = 36;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semanticLabel,
    excludeSemantics: true,
    child: GeometryLtr(
      child: Row(
        children: <Widget>[
          for (final day in days)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: LayoutBuilder(
                      builder: (context, constraints) => RingProgress(
                        value: day.value ?? 0,
                        size: constraints.maxWidth.clamp(0.0, _largest),
                        strokeWidth: 4.5,
                        semanticLabel: day.label,
                        semanticValue: '',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ReadingDirection(
                    child: Text(
                      day.label,
                      style: day.isCurrent
                          ? AppText.weighted(
                              AppText.meta,
                              FontWeight.w600,
                            ).copyWith(color: AppColors.ink)
                          : AppText.meta,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
