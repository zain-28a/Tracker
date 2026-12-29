import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/models.dart';
import '../../domain/scoring/scoring.dart';
import '../../ui/charts/charts.dart';
import '../../ui/controls/controls.dart';
import 'entry_form.dart';
import 'entry_text.dart';

/// How the chosen day stands: the day's total, which rolls when an entry is
/// saved or deleted, the goal in words and the progress toward it.
class EntryTotal extends StatelessWidget {
  /// Shows the day of [form].
  const EntryTotal({super.key, required this.form});

  /// The sheet's state.
  final EntryForm form;

  @override
  Widget build(BuildContext context) {
    final text = EntryText.of(context);
    final result = form.result;
    final config = result.config;
    final type = config?.primaryFieldType ?? form.tracker.primaryField?.type ?? FieldType.text;
    final goal = config == null ? null : text.goal(config);
    final progress = config == null ? null : _progress(config, result.total);
    final color = Color(form.tracker.color);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            ColorDot(color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(_label(text, type), style: AppText.tileTitle),
                  if (goal != null) Text(goal, style: AppText.meta),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            _figure(text, type, config, result),
          ],
        ),
        if (progress != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          ProgressTrack(value: progress, color: color),
        ],
      ],
    );
  }

  static String _label(EntryText text, FieldType type) => switch (type.measureUnit) {
    MeasureUnit.seconds || MeasureUnit.number => text.l10n.entryTotal,
    MeasureUnit.rating => text.l10n.entryAverage,
    MeasureUnit.minutesIntoDay => text.l10n.entryLatestTime,
    MeasureUnit.done => text.l10n.entryStatus,
    null => text.l10n.entryCount,
  };

  /// How full the track is. A limit fills up as it is used; a time of day
  /// and yes/no have no "part of the way".
  static double? _progress(ScoringConfig config, double? total) {
    final goal = config.effectiveGoal;
    final target = goal.type == GoalType.atMost ? goal.upper : goal.lower;
    if (!goal.isSet || target == null || target <= 0) return null;
    return switch (config.primaryFieldType) {
      FieldType.timeOfDay || FieldType.yesNo => null,
      _ => (total ?? 0) / target,
    };
  }

  Widget _figure(EntryText text, FieldType type, ScoringConfig? config, DayResult result) {
    final total = result.total;
    Widget phrase(String value, {bool faint = false}) => Text(
      value,
      style: AppText.heading.copyWith(color: faint ? AppColors.muted : AppColors.ink),
    );
    switch (type.measureUnit) {
      case MeasureUnit.seconds:
        return RollingDuration(duration: Duration(seconds: (total ?? 0).round()));
      case MeasureUnit.number:
        return _Figure(value: total ?? 0, unit: config?.unit ?? form.tracker.primaryField?.unit);
      case MeasureUnit.rating:
        return total == null
            ? phrase(text.l10n.entryNothingYet, faint: true)
            : _Figure(value: double.parse(total.toStringAsFixed(1)));
      case MeasureUnit.minutesIntoDay:
        if (total == null) return phrase(text.l10n.entryNothingYet, faint: true);
        final startHour = config?.dayStartHour ?? 0;
        return phrase(text.minutes((total + startHour * 60) % TimeOfDayValue.minutesPerDay));
      case MeasureUnit.done:
        return phrase(
          (total ?? 0) > 0 ? text.l10n.entryDone : text.l10n.entryNotDone,
          faint: (total ?? 0) <= 0,
        );
      case null:
        return _Figure(value: form.logs.length);
    }
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, this.unit});

  final num value;
  final String? unit;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: directionOfText(unit ?? ''),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        RollingNumber(value: value, style: AppText.figureLarge),
        if (unit case final unit? when unit.isNotEmpty) ...<Widget>[
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 90),
            child: Text(
              unit,
              style: AppText.rowTitle.copyWith(color: AppColors.muted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    ),
  );
}

/// A length of time whose hours and minutes roll to each new value: `1 h
/// 20 min`, with the units small and quiet beside the figures.
class RollingDuration extends StatelessWidget {
  /// Shows [duration], to the minute.
  const RollingDuration({super.key, required this.duration, this.style});

  /// The length of time.
  final Duration duration;

  /// The style of the figures; [AppText.figureLarge] by default.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final text = EntryText.of(context);
    final figure = style ?? AppText.figureLarge;
    final minutes = duration.inMinutes;
    // A session shorter than a minute still shows that something was logged.
    final inSeconds = minutes == 0 && duration.inSeconds > 0;
    final hours = minutes ~/ 60;
    List<Widget> part(String key, num value, String unit) => <Widget>[
      RollingNumber(key: ValueKey<String>(key), value: value, style: figure),
      const SizedBox(width: 3),
      Text(unit, style: AppText.rowTitle.copyWith(color: AppColors.muted)),
    ];
    return Semantics(
      label: text.duration(duration),
      excludeSemantics: true,
      child: Directionality(
        textDirection: directionOfText(text.l10n.unitHourShort),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            if (hours > 0) ...<Widget>[
              ...part('h', hours, text.l10n.unitHourShort),
              const SizedBox(width: 7),
            ],
            if (inSeconds)
              ...part('s', duration.inSeconds, text.l10n.unitSecondShort)
            else
              ...part('m', minutes % 60, text.l10n.unitMinuteShort),
          ],
        ),
      ),
    );
  }
}
