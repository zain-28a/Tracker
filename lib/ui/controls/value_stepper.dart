import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import '../depth/press_reaction.dart';
import 'buttons.dart';
import 'glyphs.dart';
import 'hold_pressable.dart';

/// A number between a minus and a plus button. Holding a button repeats,
/// faster and faster; each step ticks. Minus is at the left in both
/// languages.
class ValueStepper extends StatelessWidget {
  /// Creates a stepper.
  const ValueStepper({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    required this.decreaseLabel,
    required this.increaseLabel,
    this.min = 0,
    this.max = double.infinity,
    this.step = 1,
    this.format,
    this.valueWidth = 64,
  }) : assert(step > 0 && min <= max);

  /// The current number.
  final num value;

  /// Called with the new number after each step.
  final ValueChanged<num> onChanged;

  /// Names the number for assistive technology.
  final String semanticLabel;

  /// Names the minus button.
  final String decreaseLabel;

  /// Names the plus button.
  final String increaseLabel;

  /// The smallest number; the minus button is off there.
  final num min;

  /// The largest number; the plus button is off there.
  final num max;

  /// The size of one step.
  final num step;

  /// Turns the number into text; [AppFormat.number] by default.
  final String Function(num value)? format;

  /// The width kept for the number, so that the buttons never move.
  final double valueWidth;

  String _text(num value) => format?.call(value) ?? AppFormat.number(value);

  /// [value] moved one step in [direction], on whole steps from [min] and
  /// without the noise of decimal arithmetic.
  num _next(int direction) {
    final raw = (value + step * direction).clamp(min, max);
    return raw is int ? raw : double.parse(raw.toStringAsFixed(6));
  }

  @override
  Widget build(BuildContext context) {
    void move(int direction) {
      FeedbackScope.of(context).play(FeedbackToken.tick);
      onChanged(_next(direction));
    }

    final canDecrease = value > min;
    final canIncrease = value < max;
    final decrease = canDecrease ? () => move(-1) : null;
    final increase = canIncrease ? () => move(1) : null;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      value: _text(value),
      increasedValue: canIncrease ? _text(_next(1)) : null,
      decreasedValue: canDecrease ? _text(_next(-1)) : null,
      onIncrease: increase,
      onDecrease: decrease,
      child: GeometryLtr(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _StepButton(glyph: Glyph.minus, label: decreaseLabel, onTrigger: decrease),
            ExcludeSemantics(
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: valueWidth),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: ReadingDirection(
                    child: Text(
                      _text(value),
                      style: AppText.figureHeroUnit.copyWith(color: AppText.figureRow.color),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ),
            _StepButton(glyph: Glyph.plus, label: increaseLabel, onTrigger: increase),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.glyph, required this.label, required this.onTrigger});

  final Glyph glyph;
  final String label;
  final VoidCallback? onTrigger;

  @override
  Widget build(BuildContext context) => PressReaction(
    builder: (context, press, onPressedChanged) => HoldPressable(
      onTrigger: onTrigger,
      repeats: true,
      semanticLabel: label,
      pressedScale: 0.93,
      borderRadius: AppRadii.pillBorder,
      onPressedChanged: onPressedChanged,
      child: CircleFace(
        icon: GlyphIcon(glyph, size: 13, stroke: 2.2),
        press: press,
        enabled: onTrigger != null,
      ),
    ),
  );
}
