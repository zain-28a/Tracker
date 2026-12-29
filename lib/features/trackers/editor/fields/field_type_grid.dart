import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/pressable.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/models/models.dart';
import '../../../../ui/controls/controls.dart';
import '../../../../ui/sheets/app_sheet.dart';

/// The mark of each field type.
IconData fieldTypeIcon(FieldType type) => switch (type) {
  FieldType.timeRange => Icons.linear_scale_rounded,
  FieldType.timeOfDay => Icons.schedule_rounded,
  FieldType.duration => Icons.hourglass_bottom_rounded,
  FieldType.number => Icons.tag_rounded,
  FieldType.yesNo => Icons.check_circle_outline_rounded,
  FieldType.rating => Icons.star_outline_rounded,
  FieldType.singleSelect => Icons.radio_button_checked_rounded,
  FieldType.multiSelect => Icons.checklist_rounded,
  FieldType.text => Icons.notes_rounded,
};

/// Opens the nine field types and returns the chosen one, or `null`.
Future<FieldType?> showFieldTypeSheet(BuildContext context) => showAppSheet<FieldType>(
  context,
  title: context.l10n.editorFieldPickType,
  barrierLabel: context.l10n.actionClose,
  builder: (context) =>
      FieldTypeGrid(onPicked: (type) => AppSheetController.of(context).close(type)),
);

/// The nine field types as raised keys, three to a row.
class FieldTypeGrid extends StatelessWidget {
  /// Creates the grid.
  const FieldTypeGrid({super.key, required this.onPicked});

  /// Called with the chosen type.
  final ValueChanged<FieldType> onPicked;

  static const int _columns = 3;

  @override
  Widget build(BuildContext context) {
    const types = FieldType.values;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < types.length; i += _columns) ...<Widget>[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              for (final (j, type) in types.skip(i).take(_columns).indexed) ...<Widget>[
                if (j > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _TypeKey(
                    key: ValueKey<FieldType>(type),
                    type: type,
                    onPressed: () => onPicked(type),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _TypeKey extends StatelessWidget {
  const _TypeKey({super.key, required this.type, required this.onPressed});

  final FieldType type;
  final VoidCallback onPressed;

  static const double _radius = 18;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.editorFieldType(type.name);
    return PressReaction(
      builder: (context, press, onPressedChanged) => Pressable(
        onPressed: onPressed,
        semanticLabel: '$label. ${context.l10n.editorFieldTypeHint(type.name)}',
        excludeSemantics: true,
        pressedScale: 0.95,
        borderRadius: BorderRadius.circular(_radius),
        onPressedChanged: onPressedChanged,
        child: AnimatedBuilder(
          animation: press,
          builder: (context, child) => CustomPaint(painter: _KeyPainter(press.value), child: child),
          child: SizedBox(
            height: 80,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(fieldTypeIcon(type), size: 22, color: AppColors.ink),
                  const SizedBox(height: 7),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: AppText.weighted(
                          AppText.caption,
                          FontWeight.w500,
                        ).copyWith(color: AppColors.soft),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KeyPainter extends CustomPainter {
  const _KeyPainter(this.press);

  final double press;

  @override
  void paint(Canvas canvas, Size size) =>
      drawRaised(canvas, Offset.zero & size, _TypeKey._radius, RaisedStyle.dark, press: press);

  @override
  bool shouldRepaint(_KeyPainter oldDelegate) => oldDelegate.press != press;
}
