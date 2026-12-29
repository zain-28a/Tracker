import 'package:flutter/widgets.dart';

import '../../../../core/direction.dart';
import '../../../../core/feedback/feedback_service.dart';
import '../../../../core/motion/pressable.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../ui/depth/surface_painting.dart';
import '../editor_text.dart';
import '../widgets/select_mark.dart';

/// The seven days of the week as round switches. The week runs left to right
/// in both languages, like every other time axis in the app.
class WeekdayRow extends StatelessWidget {
  /// Creates the row.
  const WeekdayRow({super.key, required this.selected, required this.onChanged});

  /// The chosen days, Monday being 1.
  final Set<int> selected;

  /// Called with the new set.
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = EditorText.of(context);
    return GeometryLtr(
      child: Row(
        children: <Widget>[
          for (final day in weekDaysInOrder)
            Expanded(
              child: _Day(
                key: ValueKey<String>('weekday-$day'),
                letter: text.weekdayLetter(day),
                name: text.weekday(day),
                selected: selected.contains(day),
                onPressed: () => onChanged(
                  selected.contains(day)
                      ? selected.difference(<int>{day})
                      : <int>{...selected, day},
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    super.key,
    required this.letter,
    required this.name,
    required this.selected,
    required this.onPressed,
  });

  final String letter;
  final String name;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    feedback: selected ? FeedbackToken.toggleOff : FeedbackToken.toggleOn,
    selected: selected,
    semanticLabel: name,
    excludeSemantics: true,
    pressedScale: 0.9,
    borderRadius: AppRadii.pillBorder,
    child: SizedBox(
      height: 48,
      child: Center(
        child: SelectMark(
          selected: selected,
          builder: (context, t) => SizedBox.square(
            dimension: 38,
            child: CustomPaint(
              painter: _DayPainter(t),
              child: Center(
                child: Text(
                  letter,
                  style: AppText.tileTitle.copyWith(
                    color: Color.lerp(AppColors.soft, AppColors.onWhite, t),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DayPainter extends CustomPainter {
  const _DayPainter(this.t);

  final double t;

  static const RaisedStyle _chosen = RaisedStyle(
    face: AppColors.whiteButton,
    rim: AppColors.ink,
    shadowOffset: 2,
    shadowSigma: 1.5,
  );

  @override
  void paint(Canvas canvas, Size size) => drawRaised(
    canvas,
    Offset.zero & size,
    AppRadii.pill,
    RaisedStyle.lerp(RaisedStyle.dark, _chosen, t),
  );

  @override
  bool shouldRepaint(_DayPainter oldDelegate) => oldDelegate.t != t;
}
