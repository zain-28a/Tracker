import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/pressable.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_metrics.dart';
import '../../../../ui/depth/surface_painting.dart';
import '../../../../ui/sheets/app_sheet.dart';
import '../../tracker_icons.dart';
import '../widgets/select_mark.dart';

/// Opens the icon set and returns the key of the chosen icon, or `null` when
/// the sheet is closed without a choice.
Future<String?> showIconSheet(
  BuildContext context, {
  required String selected,
  required Color color,
}) => showAppSheet<String>(
  context,
  title: context.l10n.editorIconTitle,
  barrierLabel: context.l10n.actionClose,
  detents: const <SheetDetent>{SheetDetent.half, SheetDetent.full},
  builder: (context) => _IconGrid(selected: selected, color: color),
);

class _IconGrid extends StatelessWidget {
  const _IconGrid({required this.selected, required this.color});

  final String selected;
  final Color color;

  static const double _cell = 56;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = (constraints.maxWidth / _cell).floor().clamp(4, 9);
      return Wrap(
        children: <Widget>[
          for (final MapEntry(:key, :value) in TrackerIcons.all.entries)
            SizedBox(
              width: constraints.maxWidth / columns,
              height: _cell,
              child: _IconCell(
                key: ValueKey<String>('icon-$key'),
                icon: value,
                label: context.l10n.editorIconName(key),
                color: color,
                selected: key == selected,
                onPressed: () => AppSheetController.of(context).close(key),
              ),
            ),
        ],
      );
    },
  );
}

class _IconCell extends StatelessWidget {
  const _IconCell({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: selected,
    semanticLabel: label,
    excludeSemantics: true,
    pressedScale: 0.9,
    borderRadius: AppRadii.pillBorder,
    child: SelectMark(
      selected: selected,
      builder: (context, t) => Center(
        child: SizedBox.square(
          dimension: 46,
          child: CustomPaint(
            painter: _CellPainter(t),
            child: Icon(icon, size: 24, color: Color.lerp(AppColors.soft, color, t)),
          ),
        ),
      ),
    ),
  );
}

class _CellPainter extends CustomPainter {
  const _CellPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t > 0) drawRaised(canvas, Offset.zero & size, AppRadii.pill, RaisedStyle.thumb);
  }

  @override
  bool shouldRepaint(_CellPainter oldDelegate) => oldDelegate.t != t;
}
