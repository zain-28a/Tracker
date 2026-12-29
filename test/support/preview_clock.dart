import 'package:disciline/core/time/clock.dart';

/// The clock of the preview apps: it starts on a chosen afternoon and really
/// runs. Moving [base] back lets a preview write its past.
class PreviewClock implements Clock {
  final Stopwatch _watch = Stopwatch()..start();

  /// What it showed when it started.
  DateTime base = DateTime(2026, 12, 28, 15, 20);

  @override
  DateTime now() => base.add(_watch.elapsed);
}
