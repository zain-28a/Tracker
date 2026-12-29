import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/app_scope.dart';
import '../../../core/direction.dart';
import '../../../core/feedback/feedback_service.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/motion/app_springs.dart';
import '../../../core/motion/motion_policy.dart';
import '../../../core/motion/spring_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/time/logical_day.dart';
import '../../../domain/scoring/scoring.dart';
import '../../../ui/charts/charts.dart';
import '../../../ui/controls/controls.dart';
import '../today_format.dart';

/// The brightest tile of Today: the overall adherence, its change since
/// yesterday and the last seven days as a line.
///
/// Reading the line with a finger turns the figure into that day's. When the
/// last tracker of the day is met, light passes once across the tile.
class TodayHero extends StatefulWidget {
  /// Creates the tile for the days of [week], today last.
  const TodayHero({super.key, required this.week, this.chartHeight = 70});

  /// The adherence per day, oldest first.
  final List<DayAdherence> week;

  /// The height of the chart.
  final double chartHeight;

  @override
  State<TodayHero> createState() => _TodayHeroState();
}

class _TodayHeroState extends State<TodayHero> with SingleTickerProviderStateMixin {
  late final SpringController _light = SpringController(vsync: this, spring: AppSprings.slow)
    ..addListener(_cue);

  int? _selected;
  bool _cueWaits = false;

  LogicalDate get _today => widget.week.last.day;

  static int? _percent(double? value) => value == null ? null : (value * 100).round();

  bool _isFull(List<DayAdherence> week) => _percent(week.last.value) == 100;

  /// The cue plays as the light reaches the middle of the tile, which is
  /// about when the figure lands on 100.
  void _cue() {
    if (!_cueWaits || _light.value < 0.5) return;
    _cueWaits = false;
    AppScope.of(context).feedback.play(FeedbackToken.milestone);
  }

  @override
  void didUpdateWidget(TodayHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_today != oldWidget.week.last.day) {
      _selected = null;
    } else if (_isFull(widget.week) && !_isFull(oldWidget.week)) {
      _cueWaits = true;
      _light
        ..jumpTo(0)
        ..animateTo(1, policy: MotionPolicy.of(context));
    }
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final format = TodayFormat(context);
    final week = widget.week;
    final selected = _selected;
    final shown = selected == null ? week.last : week[selected];
    final percent = _percent(shown.value);
    final before = week.length < 2 ? null : _percent(week[week.length - 2].value);
    final now = _percent(week.last.value);
    // The chart has no axis; it shows the shape of the week. The window keeps
    // a steady week calm and stays inside 0 to 100.
    final values = <double>[
      for (final day in week)
        if (day.value case final value?) value * 100,
    ];
    final floor = values.isEmpty ? 0.0 : math.max(0.0, values.reduce(math.min) - 20);
    final ceiling = values.isEmpty ? 100.0 : math.min(100.0, values.reduce(math.max) + 10);

    return DepthTile(
      hero: true,
      padding: EdgeInsets.zero,
      child: CustomPaint(
        foregroundPainter: MotionPolicy.of(context).allowsSpatial ? _LightPainter(_light) : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.tilePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                shown.day == _today ? l10n.todayAdherence : format.day(shown.day),
                style: AppText.caption,
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  if (percent == null)
                    Text(
                      TodayFormat.noValue,
                      style: AppText.figureHero.copyWith(color: AppColors.faint),
                    )
                  else ...<Widget>[
                    RollingNumber(
                      value: percent,
                      rollFrom: 0,
                      scrubbing: selected != null,
                      style: AppText.figureHero,
                      semanticLabel: '$percent%',
                    ),
                    const SizedBox(width: 6),
                    ExcludeSemantics(child: Text('%', style: AppText.figureHeroUnit)),
                  ],
                  if (now != null && before != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.md),
                    Flexible(
                      child: _FadeAway(
                        away: selected != null,
                        child: _DeltaPill(text: format.delta(now - before)),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              // One day is a dot and two are a slope that says nothing: until
              // there are three, the week stands as rings that wait to be
              // filled.
              if (values.length < 3)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: WeekRings(
                    semanticLabel: l10n.todayChart,
                    days: <RingDay>[
                      for (final day in week)
                        RingDay(
                          label: format.weekday(day.day),
                          value: day.value,
                          isCurrent: day.day == _today,
                        ),
                    ],
                  ),
                )
              else
                AreaLineChart(
                  height: widget.chartHeight,
                  showAxis: false,
                  showBubble: false,
                  minY: floor,
                  maxY: ceiling,
                  semanticLabel: l10n.todayChart,
                  onSelected: (index) => setState(() => _selected = index),
                  points: <ChartPoint>[
                    for (final day in week)
                      ChartPoint(
                        value: day.value == null ? null : day.value! * 100,
                        label: format.day(day.day),
                        valueLabel: day.value == null
                            ? TodayFormat.noValue
                            : '${AppFormat.percent(day.value!)}%',
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The small raised capsule beside the figure.
class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => RaisedSurface(
    style: RaisedStyle.dark,
    radius: AppRadii.pill,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      child: Text(
        text,
        style: AppText.caption.copyWith(color: AppColors.ink),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ),
  );
}

/// Fades its child out while [away], keeping its room.
class _FadeAway extends StatefulWidget {
  const _FadeAway({required this.away, required this.child});

  final bool away;
  final Widget child;

  @override
  State<_FadeAway> createState() => _FadeAwayState();
}

class _FadeAwayState extends State<_FadeAway> with SingleTickerProviderStateMixin {
  late final SpringController _shown = SpringController(
    vsync: this,
    value: widget.away ? 0 : 1,
    spring: AppSprings.effects,
  );

  @override
  void didUpdateWidget(_FadeAway oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.away != oldWidget.away) {
      _shown.animateTo(widget.away ? 0 : 1, policy: MotionPolicy.of(context));
    }
  }

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _shown.opacity, child: widget.child);
}

/// A soft pool of light that crosses the tile from left to right.
class _LightPainter extends CustomPainter {
  const _LightPainter(this.progress) : super(repaint: progress);

  final SpringController progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value.clamp(0.0, 1.0);
    final strength = math.sin(math.pi * t);
    if (strength < 0.01) return;
    final rect = Offset.zero & size;
    drawSoftRect(
      canvas,
      rect,
      AppRadii.tile,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(-1.4 + 2.8 * t, -1),
          radius: 0.9,
          colors: <Color>[
            AppColors.ink.withValues(alpha: 0.2 * strength),
            AppColors.ink.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_LightPainter oldDelegate) => oldDelegate.progress != progress;
}
