import 'package:flutter/widgets.dart';

import '../../core/direction.dart';
import '../../core/motion/app_curves.dart';
import '../../core/motion/app_springs.dart';
import '../../core/motion/motion_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../core/theme/app_typography.dart';
import 'number_pad.dart';
import 'reject_shake.dart';

/// Shows the number being typed on a [NumberPad]: each new digit rises into
/// place, and the whole figure shakes when an edit is refused.
class NumberReadout extends StatefulWidget {
  /// Shows [controller]'s number.
  const NumberReadout({super.key, required this.controller, this.unit, this.style});

  /// The number being typed.
  final NumberPadController controller;

  /// The unit after the figure, such as `ml`.
  final String? unit;

  /// The figure style; [AppText.figureHero] by default.
  final TextStyle? style;

  /// How far a new digit rises.
  static const double rise = 9;

  @override
  State<NumberReadout> createState() => _NumberReadoutState();
}

class _NumberReadoutState extends State<NumberReadout> with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: AppDurations.fast,
    value: 1,
  );
  late String _text = widget.controller.value;

  void _handleChange() {
    final next = widget.controller.value;
    final grew = next.length > _text.length;
    setState(() => _text = next);
    if (grew && MotionPolicy.of(context).allowsSpatial) {
      _enter.forward(from: 0);
    } else {
      _enter.value = 1;
    }
  }

  /// The typed text with thousands separators; decimals stay as typed.
  static String format(String raw) {
    if (raw.isEmpty) return '0';
    final point = raw.indexOf('.');
    final whole = point < 0 ? raw : raw.substring(0, point);
    final rest = point < 0 ? '' : raw.substring(point);
    return '${AppFormat.number(int.parse(whole), maxDecimals: 0)}$rest';
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleChange);
  }

  @override
  void didUpdateWidget(NumberReadout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_handleChange);
    widget.controller.addListener(_handleChange);
    _text = widget.controller.value;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleChange);
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = (widget.style ?? AppText.figureHero).copyWith(
      color: _text.isEmpty ? AppColors.faint : null,
    );
    final shown = format(_text);
    final head = shown.substring(0, shown.length - 1);
    final last = shown.substring(shown.length - 1);
    final unit = widget.unit;
    return Semantics(
      liveRegion: true,
      label: unit == null ? shown : '$shown $unit',
      excludeSemantics: true,
      child: RejectShake(
        signal: widget.controller.rejected,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          // The digits keep their order; an Arabic unit goes to their left.
          child: Row(
            textDirection: directionOfText(unit ?? ''),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Row(
                textDirection: TextDirection.ltr,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  if (head.isNotEmpty) Text(head, style: style),
                  AnimatedBuilder(
                    animation: _enter,
                    builder: (context, _) {
                      final t = AppCurves.enter.transform(_enter.value);
                      return Transform.translate(
                        offset: Offset(0, NumberReadout.rise * (1 - t)),
                        child: Text(
                          last,
                          style: style.copyWith(color: style.color!.withValues(alpha: t)),
                        ),
                      );
                    },
                  ),
                ],
              ),
              if (unit != null) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                Text(unit, style: AppText.figureHeroUnit),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
