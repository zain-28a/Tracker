import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/time/logical_day.dart';

/// A stretch of time.
@immutable
class HealthSpan {
  /// Creates a span. [end] is not before [start].
  const HealthSpan(this.start, this.end);

  /// When it begins.
  final DateTime start;

  /// When it ends.
  final DateTime end;

  /// How long it lasts.
  Duration get length => end.difference(start);

  @override
  bool operator ==(Object other) => other is HealthSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start..$end';
}

/// The sleep read from the device: whole sessions, and the stretches within
/// them that were spent awake.
@immutable
class SleepData {
  /// Creates a reading.
  const SleepData({this.sessions = const <HealthSpan>[], this.awake = const <HealthSpan>[]});

  /// One per recorded session. Two apps may record the same night.
  final List<HealthSpan> sessions;

  /// Awake or out of bed during a session.
  final List<HealthSpan> awake;
}

/// One heart-rate reading.
@immutable
class HeartSample {
  /// Creates a sample.
  const HeartSample(this.time, this.bpm);

  /// When it was measured.
  final DateTime time;

  /// Beats per minute.
  final double bpm;
}

/// The heart rate of one logical day.
@immutable
class HeartDay {
  /// Creates the figures.
  const HeartDay({required this.average, required this.min, required this.max});

  /// The mean of the readings, rounded.
  final int average;

  /// The lowest reading.
  final int min;

  /// The highest reading.
  final int max;
}

/// The health figures of one logical day.
@immutable
class HealthDay {
  /// Creates a day.
  const HealthDay({
    required this.date,
    this.sleeps = const <HealthSpan>[],
    this.asleep = Duration.zero,
    this.heart,
  });

  /// The logical date.
  final LogicalDate date;

  /// The sleeps that began on this day, oldest first, overlaps joined.
  final List<HealthSpan> sleeps;

  /// The time asleep in [sleeps].
  final Duration asleep;

  /// The heart rate, or `null` without readings.
  final HeartDay? heart;

  /// Whether any sleep was recorded.
  bool get hasSleep => sleeps.isNotEmpty;
}

/// Sorts [spans] and joins those that overlap or touch.
List<HealthSpan> mergeSpans(Iterable<HealthSpan> spans) {
  final sorted = <HealthSpan>[
    for (final span in spans)
      if (span.end.isAfter(span.start)) span,
  ]..sort((a, b) => a.start.compareTo(b.start));
  final merged = <HealthSpan>[];
  for (final span in sorted) {
    if (merged.isEmpty || span.start.isAfter(merged.last.end)) {
      merged.add(span);
    } else if (span.end.isAfter(merged.last.end)) {
      merged.last = HealthSpan(merged.last.start, span.end);
    }
  }
  return merged;
}

/// The time in [spans] that is not in any of [awake].
Duration asleepIn(List<HealthSpan> spans, List<HealthSpan> awake) {
  final gaps = mergeSpans(awake);
  var total = Duration.zero;
  for (final span in spans) {
    total += span.length;
    for (final gap in gaps) {
      final from = gap.start.isAfter(span.start) ? gap.start : span.start;
      final to = gap.end.isBefore(span.end) ? gap.end : span.end;
      if (to.isAfter(from)) total -= to.difference(from);
    }
  }
  return total;
}

/// The figures of each of [dates]. A sleep belongs to the logical day it began
/// on, as a whole; a heart reading to the day it was taken in.
List<HealthDay> healthDays(
  List<LogicalDate> dates, {
  required LogicalDay day,
  SleepData sleep = const SleepData(),
  List<HeartSample> heart = const <HeartSample>[],
}) {
  final nights = <LogicalDate, List<HealthSpan>>{};
  for (final span in mergeSpans(sleep.sessions)) {
    (nights[day.dateOf(span.start)] ??= <HealthSpan>[]).add(span);
  }
  final beats = <LogicalDate, List<double>>{};
  for (final sample in heart) {
    if (!sample.bpm.isFinite || sample.bpm <= 0) continue;
    (beats[day.dateOf(sample.time)] ??= <double>[]).add(sample.bpm);
  }

  HeartDay? figures(List<double>? values) {
    if (values == null) return null;
    return HeartDay(
      average: (values.reduce((a, b) => a + b) / values.length).round(),
      min: values.reduce(math.min).round(),
      max: values.reduce(math.max).round(),
    );
  }

  return <HealthDay>[
    for (final date in dates)
      HealthDay(
        date: date,
        sleeps: nights[date] ?? const <HealthSpan>[],
        asleep: asleepIn(nights[date] ?? const <HealthSpan>[], sleep.awake),
        heart: figures(beats[date]),
      ),
  ];
}
