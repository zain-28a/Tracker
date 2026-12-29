import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_metrics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../ui/controls/controls.dart';

/// The body of a question about a timer: a note and, under it, what the
/// question is about.
class TimerQuestion extends StatelessWidget {
  /// Creates the body.
  const TimerQuestion({super.key, required this.note, this.child});

  /// What is at stake.
  final String note;

  /// The timer in question.
  final Widget? child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Text(note, style: AppText.body.copyWith(color: AppColors.soft)),
      if (child != null) ...<Widget>[const SizedBox(height: AppSpacing.lg), child!],
      const SizedBox(height: AppSpacing.sm),
    ],
  );
}

/// The answers to a question; the first one taken wins.
class TimerAnswers extends StatefulWidget {
  /// Creates the buttons.
  const TimerAnswers({
    super.key,
    required this.primary,
    required this.onPrimary,
    this.secondary,
    this.onSecondary,
  });

  /// The label of the white button.
  final String primary;

  /// What it does.
  final Future<void> Function(BuildContext context) onPrimary;

  /// The label of the quiet button, if there is one.
  final String? secondary;

  /// What it does.
  final Future<void> Function(BuildContext context)? onSecondary;

  @override
  State<TimerAnswers> createState() => _TimerAnswersState();
}

class _TimerAnswersState extends State<TimerAnswers> {
  bool _answered = false;

  void _answer(Future<void> Function(BuildContext context) action) {
    if (_answered) return;
    _answered = true;
    unawaited(action(context));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      PrimaryButton(label: widget.primary, onPressed: () => _answer(widget.onPrimary)),
      if (widget.secondary != null) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        GhostButton(label: widget.secondary!, onPressed: () => _answer(widget.onSecondary!)),
      ],
    ],
  );
}
